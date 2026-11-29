/* ---------- Offline co-op link ----------
   Two phones on the same Wi-Fi or hotspot talk directly over WebRTC data channels. There is no server:
   the host's connection offer and the guest's reply are squeezed into short codes and passed by QR code
   (each phone scans the other's screen). Only host candidates are used, so no internet is needed. */
const Net = (() => {
  const handlers = {};
  let pc = null, rel = null, fast = null, lostTimer = 0;
  const N = { connected: false, onState: null, role: null, lastError: '', stats: { tx: 0, rx: 0, txFast: 0, rxFast: 0, drop: 0 } };

  const b64u = bytes => btoa(String.fromCharCode(...bytes)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  const unb64u = s => { s = s.replace(/-/g, '+').replace(/_/g, '/'); while (s.length % 4) s += '='; return Array.from(atob(s), ch => ch.charCodeAt(0)); };

  // SDP <-> short code: version, kind (o = offer, a = answer), ICE user/password, DTLS fingerprint, host candidates.
  function pack(sdp, kind) {
    const get = re => { const m = sdp.match(re); return m ? m[1] : ''; };
    const ufrag = get(/a=ice-ufrag:(\S+)/), pwd = get(/a=ice-pwd:(\S+)/), fp = get(/a=fingerprint:sha-256 (\S+)/);
    if (!ufrag || !pwd || !fp) throw new Error('bad sdp');
    const seen = new Set(), cands = [];
    for (const m of sdp.matchAll(/a=candidate:\S+ 1 udp \d+ (\S+) (\d+) typ host/g)) {
      const ip = m[1], port = +m[2], key = ip + ':' + port;
      if (seen.has(key)) continue; seen.add(key);
      if (/^\d+\.\d+\.\d+\.\d+$/.test(ip)) { if (ip.startsWith('169.254.')) continue; cands.push(b64u([...ip.split('.').map(Number), port >> 8, port & 255])); }
      else if (/\.local$/.test(ip)) cands.push('!' + ip.slice(0, -6) + ':' + port);
    }
    const fpb = fp.split(':').map(h => parseInt(h, 16));
    return ['C1', kind, ufrag, pwd, b64u(fpb), cands.join(',')].join('.');
  }
  function unpack(code) {
    const f = String(code).trim().split('.');
    if (f[0] !== 'C1' || f.length < 6) throw new Error('not a co-op code');
    const kind = f[1], ufrag = f[2], pwd = f[3], fp = unb64u(f[4]).map(b => b.toString(16).toUpperCase().padStart(2, '0')).join(':');
    const cands = f.slice(5).join('.').split(',').filter(Boolean);
    const L = ['v=0', 'o=- ' + Math.floor(Math.random() * 1e12) + ' 2 IN IP4 127.0.0.1', 's=-', 't=0 0', 'a=group:BUNDLE 0', 'a=msid-semantic: WMS',
      'm=application 9 UDP/DTLS/SCTP webrtc-datachannel', 'c=IN IP4 0.0.0.0', 'a=ice-ufrag:' + ufrag, 'a=ice-pwd:' + pwd, 'a=ice-options:trickle',
      'a=fingerprint:sha-256 ' + fp, 'a=setup:' + (kind === 'o' ? 'actpass' : 'active'), 'a=mid:0', 'a=sctp-port:5000', 'a=max-message-size:262144'];
    cands.forEach((c, i) => {
      let ip, port;
      if (c[0] === '!') { const j = c.lastIndexOf(':'); ip = c.slice(1, j) + '.local'; port = +c.slice(j + 1); }
      else { const b = unb64u(c); ip = b.slice(0, 4).join('.'); port = (b[4] << 8) | b[5]; }
      L.push('a=candidate:' + (i + 1) + ' 1 udp ' + (2122260223 - i) + ' ' + ip + ' ' + port + ' typ host generation 0');
    });
    L.push('a=end-of-candidates');
    return { kind, desc: { type: kind === 'o' ? 'offer' : 'answer', sdp: L.join('\r\n') + '\r\n' }, cands: cands.length };
  }

  function setState(s, info) { if (N.onState) N.onState(s, info); }
  function lost(why) {
    if (!pc) return;
    const was = N.connected;
    close();
    setState(was ? 'lost' : 'failed', why);
  }
  function close() {
    clearTimeout(lostTimer);
    N.connected = false;
    if (pc) { try { pc.close(); } catch (e) { /* already closed */ } }
    pc = rel = fast = null;
  }
  function make() {
    close();
    pc = new RTCPeerConnection({ iceServers: [] });
    rel = pc.createDataChannel('rel', { negotiated: true, id: 0, ordered: true });
    fast = pc.createDataChannel('fast', { negotiated: true, id: 1, ordered: false, maxRetransmits: 0 });
    const myPc = pc;
    for (const ch of [rel, fast]) {
      ch.onmessage = e => { if (ch === fast) N.stats.rxFast++; else N.stats.rx++; let m; try { m = JSON.parse(e.data); } catch (err) { return; } const h = handlers[m.k]; if (h) { try { h(m.d); } catch (err) { console.error('net handler', m.k, err); } } };
      ch.onopen = () => { if (myPc === pc && rel.readyState === 'open' && fast.readyState === 'open' && !N.connected) { N.connected = true; setState('connected'); } };
      ch.onclose = () => { if (myPc === pc) lost('closed'); };
    }
    pc.onconnectionstatechange = () => {
      if (myPc !== pc) return;
      const s = pc.connectionState;
      if (s === 'failed' || s === 'closed') lost(s);
      else if (s === 'disconnected') { clearTimeout(lostTimer); lostTimer = setTimeout(() => { if (myPc === pc && pc.connectionState === 'disconnected') lost('disconnected'); }, 5000); }
      else if (s === 'connected') clearTimeout(lostTimer);
    };
  }
  function gathered() {
    return new Promise(res => {
      if (pc.iceGatheringState === 'complete') return res();
      const t = setTimeout(res, 3000);
      pc.addEventListener('icegatheringstatechange', () => { if (pc && pc.iceGatheringState === 'complete') { clearTimeout(t); res(); } });
    });
  }
  // Camera permission also lets the browser share the phone's real local address (instead of a .local alias),
  // which connects more reliably on hotspots.
  async function warmCamera() {
    try { const s = await navigator.mediaDevices.getUserMedia({ video: true, audio: false }); s.getTracks().forEach(t => t.stop()); return true; } catch (e) { return false; }
  }
  N.supported = () => typeof RTCPeerConnection === 'function';
  N.host = async () => {
    N.role = 'host';
    make();
    const offer = await pc.createOffer(); await pc.setLocalDescription(offer); await gathered();
    return pack(pc.localDescription.sdp, 'o');
  };
  N.join = async code => {
    const u = unpack(code); if (u.kind !== 'o') throw new Error('that is a reply code, scan the host code');
    N.role = 'guest';
    make();
    await pc.setRemoteDescription(u.desc);
    const ans = await pc.createAnswer(); await pc.setLocalDescription(ans); await gathered();
    return pack(pc.localDescription.sdp, 'a');
  };
  N.accept = async code => {
    const u = unpack(code); if (u.kind !== 'a') throw new Error('that is a host code, scan the reply');
    if (!pc) throw new Error('not hosting');
    await pc.setRemoteDescription(u.desc);
  };
  N.on = (k, fn) => { handlers[k] = fn; };
  N.send = (k, d, isFast) => {
    const ch = isFast ? fast : rel;
    if (!ch || ch.readyState !== 'open') { N.stats.drop++; return false; }
    if (isFast && ch.bufferedAmount > 200000) { N.stats.drop++; return false; } // drop a snapshot rather than queue up lag
    try { ch.send(JSON.stringify({ k, d })); if (isFast) N.stats.txFast++; else N.stats.tx++; return true; } catch (e) { N.stats.drop++; N.lastError = String(e); return false; }
  };
  N.close = () => { close(); N.role = null; };
  N.warmCamera = warmCamera;
  N.pack = pack; N.unpack = unpack;
  return N;
})();

/* QR scanning with the phone camera (Chrome on Android has a built-in barcode detector). */
const Scanner = (() => {
  let stream = null, alive = false;
  const S = {};
  S.supported = () => typeof window.BarcodeDetector === 'function' && !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia);
  S.start = async (video, onCode) => {
    S.stop();
    const det = new window.BarcodeDetector({ formats: ['qr_code'] });
    stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' }, audio: false });
    video.srcObject = stream; video.setAttribute('playsinline', ''); await video.play();
    alive = true;
    const tick = async () => {
      if (!alive) return;
      try { const r = await det.detect(video); if (r && r.length && alive) { const v = r[0].rawValue; S.stop(); video.srcObject = null; onCode(v); return; } } catch (e) { /* frame not ready */ }
      setTimeout(tick, 180);
    };
    tick();
  };
  S.stop = () => { alive = false; if (stream) { stream.getTracks().forEach(t => t.stop()); stream = null; } };
  return S;
})();
