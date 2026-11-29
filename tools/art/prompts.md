# AI art prompts (Figma `generate_image`, model `gemini-3.1-flash-image`, 1024x1024)

Sources are saved to `art_src/ai/<sprite id>.png` (not in git; `urls.txt` there lists the Figma links, which expire
after 7 days), then `python -I tools/art/ai_sprites.py <ids>` rebuilds the sprite strips.
The free Figma plan allows about 10 images a day; the limit resets at 00:00 UTC.

The look the user approved (2026-11-29): heroes and small enemies chibi and simple, bosses detailed like King Cabbage.
Keep every design original: no red band on Gusto's toque (with the mustache it read like a famous game hero).

## Hero / small enemy template
> {Hero|Small enemy} sprite for an original top-down action roguelike mobile game, designed to read clearly at small
> size on a phone. {DESCRIPTION}. Full body, {standing,} facing the viewer in a 3/4 view seen slightly from above.
> Art style: adorable chibi proportions (oversized head about half the body height), big shiny expressive eyes, thick
> bold dark outlines, simple clean shapes with few small details, smooth cel shading with soft warm rim light and glossy
> highlights, vibrant saturated colors with strong contrast. Centered with generous margin. Plain flat solid light grey
> background, no ground shadow, no text, no props.

## Boss template
> Boss character sprite for an original top-down action roguelike mobile game. {DESCRIPTION}. Full body, facing the
> viewer in a 3/4 view seen slightly from above. Big, heavy, imposing but cute proportions. Premium mobile game art
> style: bold clean dark outlines, soft cel shading with warm rim light, glossy highlights, vibrant saturated colors,
> crisp readable silhouette, high detail. Centered, the whole character in frame with generous margin. Plain flat
> solid light grey background, no ground shadow, no text, no props.

## Done
chef_gusto, chef_rosa, chef_brutus, chef_yuki, enemy_tomato, boss_cabbage

## Still to make
- chef_nonna: sweet tiny plump grandmother, silver hair bun, round gold-rimmed glasses, rosy cheeks, lavender cardigan
  over a small-flower dress, white apron with a wooden spoon in the pocket, purple slippers
- enemy_onion: purple onion that cries while it attacks, papery layers, curly sprout, watery angry eyes
- enemy_broccoli: bushy dark-green floret head, pale stalk body, flexing bodybuilder arms, angry grin
- enemy_carrot: upright carrot sniper, leafy tuft, black sunglasses, smug smirk
- enemy_egg: nervous cracked egg with a lit fuse on top, panicked eyes
- enemy_sausage: plump glossy sausage leaning forward to charge, tied ends
- enemy_cone: stationary waffle-cone turret, pink strawberry scoop head with sprinkles and a cherry
- enemy_pea: green pod split open, three angry peas inside like a mouth
- enemy_peaMini: one tiny angry pea with tiny legs
- enemy_jalapeno: green jalapeno with a tiny flame on its stem, sweat drops
- enemy_burger: tank burger, angry eyes peeking between bun and patty
- enemy_mouse: sneaky grey kitchen mouse, big pink ears, crouched to pounce
- enemy_bubbly: champagne bottle, gold foil neck, cork popping, fizz
- boss_sundae: towering sundae in a glass cup, three scoops, whipped cream crown, cherry, cold menacing face, frosty aura
- boss_chili: giant blazing red chili, stem curled like a horn, furious burning eyes, flames around it
- boss_fromage: giant round cheese wheel with holes, black top hat with red band, monocle, curled mustache, smug
- weapon icons: 60, several per image on a grid, split by tools (not written yet)
