# Rack & Ruin

A party game where friends build a bowling lane together, then race physics marbles down it to smash one shared rack of pins. Built with Godot 4.

![Marbles rolling down the track](docs/rolling.png)

![The whole track over the water](docs/track.png)

![Placing a track card](docs/track_card.png)

![Drafting pieces](docs/draft.png)

![Placing pieces in the build phase](docs/build.png)

## What's in the prototype

The game opens on the **BOWLING WIP** title screen (a working title; it's `TITLE` at the top of `scripts/main_menu.gd`, and every sign in the game uses it), with the camera slowly circling the island. From there:

- **Play** picks how many people play at this computer (1 to 4), how many **bots** join them (up to four seats in all), how many frames (3, 5 or 10), whether marbles bump and which **pieces** can turn up in the draft (see below), then starts a local match on a short READY? screen (press Space or Y to start). The default is one person and one bot.
- **Daily challenge** is one track a day, the same for everyone, with a few pieces already on the lane. Beat your best score on it (see below).
- **The Hub** drops everyone onto a small floating island to roll about, hop and try things out (see below).
- **Online** hosts or joins a game over the internet or your home network (see below).
- **Settings** has fullscreen, vsync, the **retro look** (OFF, LOUNGE or ARCADE, see Art direction), **graphics** (LOW, MEDIUM or HIGH), volume, camera shake, **UI shake** (the little jolt when you press a button), controller **rumble** on/off, strike replay on/off, an FPS counter, **wild frames** on/off, **last picks first** on/off (a head start in the draft for whoever is behind, see below), **haunt** on/off (one last spook after you fall off, see below), **TOO EASY!** on/off (no sweep bonus when everyone makes it and every pin falls, see below) and **player symbols** on/off (colour-blind friendly shapes, see below). Long menu pages scroll (following the highlighted row) so they fit small screens. Settings and the last match options are saved on this computer (`user://settings.cfg`).
- **How to play** is a short picture guide to a frame: draft a piece, build it into the lane, then roll and smash the pins (see below). Its **PIECE GUIDE** button lists every piece in the game.
- **Controls**, **Credits** and **Quit**.

During a match (or on the island), **Esc** opens the pause menu: RESUME, RETRY FRAME, **PHOTO MODE** (see below), SETTINGS, CONTROLS and QUIT TO MENU.

### How to play guide

![The How to play guide](docs/how_to_play.png)

The first time anyone starts a match on this computer, a short guide pops up over the READY? screen. It has three little animated pictures, one per step of a frame: **Draft** (grab a piece card with your pointer), **Build** (slide, turn and drop your piece on a winding lane) and **Roll** (race down the twisty lane to the pins). Under each picture are the buttons for that step, drawn like real keyboard keys and controller buttons (for example the WASD keys or the left stick to move, Space or A to grab). Press **NEXT** (or right) to flip through, **BACK** (or left) to go back, and **GOT IT!** or **SKIP** (or Esc) to start playing. It only pops up once; after that it's always on the title screen under **HOW TO PLAY**. The game remembers you've seen it in `user://settings.cfg`, so deleting that file brings the pop-up back.

The pictures are drawn in code in `scripts/how_to_play.gd`, and the words and button prompts for each step are in the `STEPS` list at the top of that file if you want to change them.

### Piece guide

![The PIECE GUIDE page](docs/piece_guide.png)

On **HOW TO PLAY**, press **PIECE GUIDE** (or press down from NEXT on a keyboard or controller) to see every piece you can draft, in three groups: **PIECES** (they stay on the lane), **TRACK CARDS** (they reshape the track, names in gold) and **ITEMS** (the bomb). Each one has its picture (the same little picture as its draft card), what it does, and a playing tip, like "Turn it to aim the punch at an open edge for a TRAPPED! point". Pieces from the latest update say **NEW!**. It works from the pop-up before your first match too, so a new friend can read up before playing. Esc or BACK goes back to HOW TO PLAY.

The tips live in `TIPS` in `scripts/piece_guide.gd`, one short line per piece; the name and "what it does" come from `scripts/piece_catalog.gd`. Tip: when you add a new piece, give it a tip there too. `tests/test_piece_guide.gd` fails if a piece has none, so you can't forget.

### Choosing the pieces

![The PIECES page, with a few pieces switched off](docs/piece_picker.png)

On **PLAY**, press **PIECES** to choose what can turn up in the draft. Every piece, item and track card has its own **ON / OFF** row (press left/right, or click it), in three groups: **ON THE LANE**, **ITEMS** and **TRACK CARDS**. Pieces switched **OFF** fade out and never turn up in a draft crate or a chaos crate. The count at the top says how many are on, **ALL ON** puts everything back, and the PIECES button says how many are off (like **PIECES · 3 OFF**) so you don't forget.

Handy for leaving out a piece your friends hate, or for a silly match of nothing but bombs and booster pads. A few safety rules: if any track cards are on, every crate still has at least one (once there's a track); if you switch every track card off, crates just come without one; and if you switch **everything** off, the game plays with everything rather than dealing empty crates. Online, the host has the same PIECES button in the lobby, and the host's choice counts for everyone. The **daily challenge** always uses every piece, so it stays the same for everyone.

Your choice is saved with your settings (`user://settings.cfg`). The rules are `random_crate()` and `allowed()` in `scripts/piece_catalog.gd`.

### Daily challenge

![The DAILY CHALLENGE page on the title screen](docs/daily_challenge.png)

Pick **DAILY CHALLENGE** on the title screen. Every day there's one track for everyone: the date picks its shape, its world, its lane width and scenery, **three pieces already sitting on the lane**, and even which pieces turn up in each frame's crate. So if you and a friend both play it today, you get exactly the same challenge; tomorrow brings a new one.

- It's **5 frames**, with the people at this computer (choose 1 to 4 on the page) and **no bots**: it's you against your own best.
- Play it as often as you like that day. Your **best score today** is kept for each player and shown on the page, and at the end of a go the scoreboard shows TODAY'S BEST, with **NEW BEST!** when you beat it (on your own the title says NEW BEST! or YOU SCORED 34).
- Play on days in a row to build a **STREAK** (shown on the page once it's 2 days or more).
- There's no RETRY FRAME on the pause menu in a daily challenge: every roll counts.
- The top of the screen says **DAILY** next to the frame number, and the READY? screen shows the date.

Scores and streaks are saved on this computer in `user://daily.cfg` (delete it to start fresh). The code is in `scripts/daily_challenge.gd`: change `FRAMES`, `PIECES_PLACED` or the `STARTER_PIECES` list at the top to tune it. Tip: the "same for everyone" part works because the date is turned into a number (a *seed*) and every random pick uses it, so the same date always rolls the same dice.

### The Hub

![The hub](docs/hub.png)

A jungle island to warm up on and explore. It's its own place, high above a sea of clouds with its own sky; the match lake and track are hidden while you're there. Tall mossy rock cliffs ring the island like a jungle valley, with far-off jungle mountains all round, and gorges in the cliffs where the bridges lead out. Roll with your lean keys (forward is away from the camera) and hop with your place key. Nothing here counts.

Only people come to the island (no bots). The camera is a free third-person camera that follows your marble anywhere on the island, so you can explore. Turn it with **Z / X**, the **right stick**, or by holding the **right mouse button** and dragging (drag up and down to look higher or lower), and use the **mouse wheel** to move it closer or further away. If you leave it alone for a second while rolling, it swings round behind you. If a wall or tree gets between the camera and your marble, the camera moves in front of it. With two or more players on one screen, it follows the middle of the group and pulls back to keep everyone in view.

![The free camera on the island](docs/island_camera.png)

![The jungle island](docs/jungle.png)

 A coloured name tag (P1, P2...) with a little arrow floats over each marble so you can always find yourself, and it grows when the camera is far away.

- **Practice run:** a winding track down from the stone START tower, with a gap to hop and a steep drop. It ends on the plaza, where a big blue pad sends you straight back to the top. The **PRACTICE RUN** pad on the plaza takes you up too.
- **Customize plate:** roll onto the pink pressure plate under the CUSTOMIZE arch to open your **closet** (see below). One player at a time.
- **Golden Ball Trophy:** anyone who has pulled the ultra-rare trophy gets it on a little stand on the east side of the plaza.
- **Casino island:** a short bridge through the north-west gorge (follow the CASINO sign) leads to **The Groovy Gutter**, an indoor 70s casino (see below). The derby, blackjack, the bar and the loot crates are all in there.
- **Ball Derby** (in the casino): a betting minigame. Roll onto the gold PLACE BETS plate, pick one of four bowling ball "horses" (Frank, Trunk, Fatty and Jakob) with left and right, set your wager with up and down (10 coins a step), and press your place key to bet. The race starts 6 seconds after the first bet, so friends can join in. Each race the horses get a random form, and the odds board shows what each one pays (a favourite might pay 2x, a long shot 7x). Win and you get your wager times the odds; lose and the wager is gone. Press your turn key to leave.
- **Your coins** show in the top right corner the whole time you're on the island.
- **Sports island:** a short wooden bridge through the north-east gorge (follow the SPORTS sign) leads to a second island (see below).
- A rope bridge off the north edge leads to a tiny lookout islet with a little vintage **biplane** on it. Roll into the plane to climb in and fly round the island: left and right turn, forward dives and back climbs, your place key gives a burst of speed and your turn key hops you out (back onto the lookout). It flies itself at a steady speed and won't go too low or too far, so you can't crash. **SKY RINGS:** eight big rings float in a loop round the island, numbered 1 to 8. Fly through them in order: the next one glows gold and a gold arrow over the plane's nose points to it. Ring 1 starts the clock, and clearing all eight shows your lap time (with your best this visit) and pays 20 coins. It's built in `scripts/biplane.gd`. There's also a cottage with a smoking chimney and a vegetable garden, benches, bunting over the plaza, hot-air balloons and flocks of birds.
- **Jungle things to explore:** stepped temple ruins with a shrine (and a waving monkey), a giant stone head, broken pillars to hop up, rock steps climbing the south-west cliff to a high ledge, bouncy giant mushrooms (roll onto the little red BOING! one and it bounces you from cap to cap), a hollow log to roll through, a glowing crystal cave in the north-east cliff, a waterfall in the east cliff with a hollow behind it, and grassy hills. Parrots fly overhead, frogs hop between lily pads on the pond, and fireflies and leaves drift about.
- **Secret gems:** six glowing gems are hidden round the jungle (the stone by the spawn says so). Roll into one to collect it: the first time each player finds each gem they get 25 coins, and a message shows how many of the six they've found. Your progress is saved with your coins (`user://profiles.cfg`) and shows next to your coins (◆ 3/6). Gems you've already found come back each visit as faint glass ghosts, so you can see which are left. Find all six to win the **Jungle Gem Crown** hat (a vine circlet with all six gems, rarity *Secret*, never in crates) and the **Treasure Hunter** achievement.
- **Hurdles** to practise hops, and a yard of real practice pieces (bumpers, a booster, a spinner, a jump ramp) behind the start tower, by the PRACTICE PIECES sign.
- **PLAY arch:** roll through it to start a match with the options from the Play page. It's dressed like the front of a bowling alley: chase lights round the sign, a giant pin statue on each side, a ball rack, a **neon LANES sign** on top (its E sputters now and then, like every old sign) and a **SHOE RENTAL** counter with a bell and cubbies of two-tone bowling shoes.
- Fall off the edge and you pop back on the plaza. **Esc** opens the pause menu, where Retry puts everyone back at the start.

![The Ball Derby](docs/derby.png)

#### Casino island

![Blackjack at the casino](docs/casino.png)

An indoor casino with a groovy 70s theme, built right into a mountain: from outside it looks like the jungle cliffs, with mossy rock columns, vines and jungle over the roof, and only the marquee and door showing. Inside: swirly carpet, wood panels, gently breathing neon signs, a ring of coloured party bulbs under the ceiling that glow up and down in slow waves, a disco ball over the dance floor, a roulette wheel, slot machines, lava lamps, and a marquee of chasing light bulbs out front. Every dealer and the bartender wears shady sunglasses and keeps an eye on the nearest marble.

- **Blackjack:** roll onto one of the four stools round the table. Up and down set your wager (10 coins a step); your place key deals, then **hits** (takes a card); your turn key **stands**. Get closer to 21 than the dealer without going over. The dealer draws until they have 17. A win pays double your wager back, a blackjack (21 with your first two cards) pays 2.5x, and a tie gives your wager back. You can't walk away mid-hand. The cards land on the felt, so people watching can follow along.
- **The bar:** roll onto the plate at the bar, pick a drink with left and right, and order with your place key. Fizzy drinks give your marble the hiccups for a while (little hops and bubbles). Fizzy Lemonade 5 coins, Root Beer Float 10, Galaxy Soda 20 (the biggest hiccups).
- **Loot crates:** the crate machine in the corner (see Loot crates below).
- **Ball Derby:** the horse track along the side wall (see above).

Built in code in `scripts/casino/casino_island.gd`, with blackjack in `scripts/casino/blackjack.gd`.

#### Sports island

![Sinking a basket off the trampoline](docs/sports.png)

- **Soccer:** a small pitch with a blue goal on the left and an orange goal on the right. Push the big ball into the orange goal to score for blue, and into the blue goal to score for orange. The scoreboard behind the pitch keeps count, everyone gets a GOAL! and confetti, and the ball goes back to the middle for kick-off. If the ball gets knocked off the pitch it comes back to the middle too.
- **Hoops:** roll onto the trampoline set into the ground and it throws you at the basketball hoop. Most throws go in (not all!). A basket gets a SWISH!, a burst of confetti and adds one to the BASKETS count on the backboard.
- **SKEE-JUMP:** a retro arcade lane under a marquee sign. Roll down the lane, hit the yellow kicker ramp and fly onto the striped board. Where you **first land** is your score: 10, 20, 30, 50, or the thin 100 strip near the back. Too slow and you're SHORT; too fast and you sail OVER into the back net for nothing. Full speed reaches about the 50; the 100 needs a hop off the end of the kicker. Three balls a game (you're put back at the start after each), and a coin for every 10 points at the end. Built in `scripts/skee_jump.gd`; the scoring bands are the `BANDS` list at the top.
  - **Perfect 300:** land all three balls in the 100 strip for a PERFECT 300!! with extra confetti, 30 coins and the **Perfect 300** achievement.
  - **HIGH SCORES board:** a purple board on posts beside the scoring board lists each player's best game, best first (the top 4). Your best is saved with your coins (`user://profiles.cfg`), so it carries over between sessions. Online it shows everyone on the island, with Steam names.
- Fall off the sports island and you come back on the sports island, not the main one.

![SKEE-JUMP](docs/big-update/skee.jpg)

![SKEE-JUMP's HIGH SCORES board after a perfect 300](docs/skee_jump.png)

It's built in code in `scripts/sports_island.gd`.

The island is built in code in `scripts/hub.gd`, with the jungle (cliffs, ruins, mushrooms, cave, waterfall, gems and critters) in `scripts/jungle.gd` (the derby is `scripts/horse_race.gd`): windmill, pond and waterfall, trees, flowers, lanterns, butterflies, drifting clouds and little floating rocks.


Looks are changed between games in the closet on the hub, not at the start of a match. Each frame has four steps, like the design doc:

1. **Draft (15 s):** a crate opens with one piece per player plus 2 extras, shown as big picture cards in the middle of the screen. Each player steers their own pointer onto a card and grabs it. First to grab a piece gets it.
2. **Build (30 s):** everyone slides their piece anywhere on the lane, turns it, and drops it, all at the same time. A ring shows your cursor and turns red where the piece won't fit. Your piece's name floats above it, and coloured arrows on the floor show which way marbles will roll through it. Pieces stay on the lane for the rest of the match.
3. **Roll (45 s max):** marbles drop through the START arch together, crash into each other, and race to one shared rack of 28 pins. The track is a classic maple bowling lane: thin boards, approach dots, a foul line just past the START arch, guide dots and seven aiming arrows. Each pin has its own little face (most look normal, some are sleepy, googly, happy or grumpy); they blink, squeeze their eyes shut when hit, and stay knocked out once they fall. You can lean your marble a little and give it a small **hop** (your place key), but the lane does most of the work. Once a marble crosses the finish line, steering and hops switch off and it just carries its momentum into the pins.
4. **Score:** pins are credited and a scoreboard shows every player's points for each frame plus the running total. Hold **Tab** to see it at any time.

### Last picks first

![P2 is last, so the draft opens with their FIRST PICK badge while everyone else waits](docs/last_picks_first.png)

To keep matches close, whoever is **last on the scoreboard** gets the first pick of the crate. From frame 2 on, the draft opens with a gold **FIRST PICK P2** banner and a gold **FIRST PICK** badge under that player's pointer. Everyone else's pointer goes see-through with a **WAIT 2** countdown: they can move it and line up a card, but can't grab anything for **2.5 seconds**. The head start ends early as soon as the first picker grabs a card. If two players are tied for last, they both get it. Nobody gets it in frame 1 or when everyone has the same score. If the draft clock runs out, first pickers are given their card before anyone else. Bots play by the same rule, and online the host decides who's last and everyone sees the badges.

Switch it off in **Settings > LAST PICKS FIRST**. The rules are in `scripts/draft_build.gd` (change `HEAD_START` to make the wait longer or shorter).

### TOO EASY!

![The TOO EASY! stamp: every marble made it and every pin fell](docs/too_easy.png)

A track nobody can miss is boring, so the game punishes it. If **every marble** (two or more) reaches the pins and **every pin falls**, the track was too easy: nobody gets the **+5 sweep bonus** (the strike bonus for clearing the rack) that frame, and a big red **TOO EASY!** stamp slams onto the screen instead of the STRIKE! banner. (Everyone making it already cancels the race bonus, so that frame is just pins, KOs and traps.) The scoreboard line for the frame says so too. So build a track that's hard, but not impossible: if one marble falls off, or one pin stays up, scoring is back to normal.

It's on to start with. Switch it off in **Settings > TOO EASY!**. Online, the host's setting decides and everyone sees the stamp. The rule is `apply_too_easy()` in `scripts/scoring.gd`, and the stamp is `show_too_easy()` in `scripts/hud.gd`.

### TRAPPED! points

![TRAPPED BY P2! as P1's marble falls off P2's pop bumper](docs/trapped.png)

Building a nasty track pays off. If a rival's marble touches **your** piece and then falls off the track within 3 seconds, you trapped it: **TRAPPED BY P2!** pops up in your colour where it fell, your controller gives a little buzz, and you get **+1 point** (which is also +1 coin). The scoreboard shows it as a purple **TRAP +1** chunk on your points bar, and the player with the most traps in a match gets the **TRAPPER** match award.

A few fair-play rules: your own piece never traps your own marble, the starting pieces in a daily challenge belong to nobody so they don't count, and if a marble bounced off two rivals' pieces on the way out, the **last** one it touched gets the credit. Magnets, fans and boosters count too, not just solid pieces. Online, the host spots the traps and everyone sees the pop-up. The rules are in `scripts/traps.gd` (change `WINDOW` to make the 3 seconds longer or shorter) and the bonus is `TRAP_BONUS` in `scripts/scoring.gd`.

### Haunt your pieces

![P1 is out, and pink ghosts pop out of P1's two bumper posts with a BOO!](docs/haunt.png)

Falling off isn't the end of your frame any more. Once your marble is **out**, you get **one haunt**: press your place key (the hop key) and a ghost in your colour pops out of **every piece you've placed** with a **BOO!**, shoving away any rival marble close to one. If the shove sends them off the track, you **TRAPPED!** them, for the usual +1. So watch your pieces and wait for the right moment.

A line above the key hints tells you when it's ready (**P1 PRESS SPACE TO HAUNT YOUR PIECES**). You get one per frame, and only while a rival is still rolling. It takes half a second after you fall before it's ready, so a last panicky hop doesn't waste it. It only works on your own pieces, not on track cards or a chaos crate's piece. Bots haunt too, and better bots react quicker.

It's on to start with. Switch it off in **Settings > HAUNT**. Online, the host's setting decides and everyone sees the ghosts. It's never used in the DAILY CHALLENGE, so everyone's daily scores compare fairly. The rules are in `scripts/haunt.gd` (change `PUSH` for a harder shove or `REACH` for a longer one), and the ghost is `scripts/haunt_ghost.gd`.

### Chaos crate

![A chaos crate bursting open over a pendulum, with another crate still falling](docs/chaos_crate.png)

Now and then, once everyone has built, a wooden crate with a big **?** on it falls out of the sky onto the track and bursts open: **CHAOS CRATE!** It leaves a surprise piece that nobody picked, like a pendulum or a spinner, with a yellow **!** warning sign floating over it. It never happens in frame 1, and after that there's about a **1 in 4** chance each frame.

The surprise piece belongs to **nobody**: it has a grey flag, and it never gives anyone TRAPPED! points or knock-out points. It always lands on a free spot, using the same checks as your own pieces, so it never pokes through a wall or sits on another piece. Bots don't know it's coming either. The dice are tied to the track, so the same track always gets the same crates; in the DAILY CHALLENGE that means everyone gets the same crates that day. Online, the host rolls the dice and tells everyone which piece landed where.

Pieces you switch off on **PLAY > PIECES** never come out of a chaos crate either. Switch it off in **Settings > CHAOS CRATE**. The rules are in `scripts/chaos_crate.gd` (change `CHANCE` to make crates more or less common, or `pieces()` to choose what can come out).

### Golden Pin

![The rack with one gold pin and a +3 floating over it](docs/golden_pin.png)

Every frame, **one pin in the rack is gold**, with a little **+3** floating over it. Knock it down and you get **3 extra points** (and so 3 extra coins) on top of the point for the pin itself, and "P2 GOT GOLD! +3" pops up in your colour. A chain reaction counts too: if your marble started it, the gold is yours. So there's something to aim at besides the middle of the rack, and sometimes it's worth racing a friend for it.

It's a different pin each frame, but never the one at the very front, because that one is too easy. The dice are tied to the track, so in the DAILY CHALLENGE everyone gets the same golden pins that day. It works with the GIANT PINS rule too, and a TOO EASY! frame still pays it. If no marble reaches the pins, the frame scores nothing, as usual. The scoreboard shows it as a **GOLD** chunk in the points bars.

It's on to start with. Switch it off in **Settings > GOLDEN PIN**. Online, the host's setting decides. To change how much it's worth, edit `WORTH` in `scripts/golden_pin.gd`. Your own Blender pin model gets painted gold as well.

### Crown Bounty

![Four marbles at the start gate, with a gold crown floating over the leader](docs/crown_bounty.png)

Being in the lead makes you a target. From the second frame on, whoever has the most points rolls with a **gold crown** floating over their marble. If **your** piece takes the crown wearer out, with a TRAPPED! or a knockout, **CROWN DOWN!** pops up and you get **+2 points** on top of the usual ones. The scoreboard says who wears it next, so you can plan a nasty surprise in the build.

Nobody wears the crown while the lead is tied, and a leader who falls off without any help pays nobody. If no marble reaches the pins, the frame scores nothing, as usual. In the BIG FINISH the bounty counts double like everything else. The scoreboard shows it as a teal **CROWN** chunk in the points bars.

It's on to start with. Switch it off in **Settings > CROWN BOUNTY**. Online, the host's setting decides. It's never used in the DAILY CHALLENGE, so everyone's daily scores compare fairly. The rules are in `scripts/crown_bounty.gd` (change `WORTH` to make the crown worth more).

### Big Finish

![The BIG FINISH splash as the last frame's draft starts: every point counts double](docs/big_finish.png)

In the **last frame of a match, every point counts double**: pins, sweep, race, knockouts, traps, the golden pin and the crown bounty (and so the coins too). So nobody is out of it until the very end. The scoreboard warns you one frame early, a big **BIG FINISH** splash opens the last draft, and the badge at the top says **POINTS x2** all frame. If the last frame is a wild frame as well, you get both at once.

On the scoreboard the extra points show as a pink **DOUBLE** chunk in the points bars. Awards and career stats still count real pins, not doubled ones (your best match score does include the doubled points). It's never used in the DAILY CHALLENGE, so everyone's daily scores compare fairly.

It's on to start with. Switch it off in **Settings > BIG FINISH**. Online, the host's setting decides. The rule itself is `apply_big_finish` in `scripts/scoring.gd`.

### Quick reactions

![Four reaction bubbles over the marbles at the start gate: laughing, thumbs up, wow and angry](docs/reactions.png)

Say something without saying anything. During the **draft**, the **build** and the **roll** (and on the scores after a frame), press your **react key** and a little speech bubble in your colour pops up over you with a picture in it: a **laughing** face, an **angry** face, a **thumbs up** or a **wow** face. Press again while it's up to swap to the next picture. It floats for about two seconds, then fades. No words and no sound, just pictures.

- **React keys:** P1 **F**, P2 **/** (slash, next to Right Shift), P3 **P**, P4 **Num +**.
- **Controller:** flick the **right stick** to pick a picture straight away: left laugh, right angry, up thumbs up, down wow.
- **Where it shows:** over your card pointer in the draft, over your build cursor in the build, and over your marble while rolling. If marbles are bunched up (like at the start gate), the bubbles shuffle apart so they don't cover each other.
- **Online:** your press goes to the host like your other buttons, and everyone sees your bubble.
- **Bots** give a thumbs up when they get a strike.

The pictures are drawn in code with simple shapes in `scripts/reactions.gd` (change `LIFE` to keep bubbles up longer). The keys are `REACT_KEYS` and `PAD_REACT` in `scripts/controls.gd`.

A match is 10 frames. Every match starts on a new random track that winds left and right, banks through its corners and has at least one steep drop, high above the water. Some tracks also have a gap. It starts empty. A marble that flies off the track splashes into the water and is out for that frame.

### Trapdoor

![Two Trapdoors: the near one has dropped open with red lamps, the far one is still shut](docs/trapdoor.png)

The **Trapdoor** is a new piece: two wooden doors set into the lane with a hazard-striped frame and a lamp on each corner. Most of the time the doors are shut and marbles roll straight over. Every 3.2 seconds the lamps **blink amber** and the doors rattle, then they **drop open** for about a second (lamps go red). A marble on the doors then falls in with a **PLUNK!** and is out for the frame, and whoever placed the trapdoor gets **+2**, just like a gutter cut. Hop over it, or time your run so you cross while it's shut. Bots hop it when they see the amber lamps.

Every trapdoor runs on the roll's clock, so online guests see the doors drop at the same moment as the host (and only the host decides who fell in). Two trapdoors open at different times, worked out from where they sit. The timing is at the top of `scripts/trapdoor.gd` (`PERIOD` for the whole cycle, `WARN_AT`, `OPEN_AT` and `SHUT_AT` for when each part starts).

### Boxing Glove

![Two Boxing Gloves on the lane: the near one punched all the way out across the hazard stripes, the far one pulled back ready to punch](docs/boxing_glove.png)

The **Boxing Glove** is a new piece: a big red glove on a spring, sitting in a striped box at one side of a hazard-striped strip. Every 2.8 seconds the lamp on its box **blinks amber** and the glove pulls back and shakes, then it **PUNCHES** out across the strip (lamp goes red). A marble in its way gets batted sideways with a **POW!**. Each punch hits a marble once. Knock a rival off the track with it and you get the **TRAPPED!** point. Hop over it, or time your run so you pass while it's resting.

When you place it, the arrow under your cursor shows which way it punches, and the rotate key turns it (punch left, right, or even straight back up the lane). Bots hop it when they see it winding up.

Like the Trapdoor, every glove runs on the roll's clock, so online guests see the punch at the same moment as the host (and only the host decides who got hit). The timing and punch strength are at the top of `scripts/boxing_glove.gd` (`PERIOD`, `WIND_AT`, `PUNCH_AT`, and `KICK` for how hard it hits).

### Ice Patch

![An Ice Patch on the lane: a pale blue sheet of ice with white cracks and snow lumps on its corners, with a marble sliding across it](docs/ice_patch.png)

The **Ice Patch** is a new piece: a slippery sheet of pale blue ice with white cracks and a snow lump on each corner. While your marble is on it, **steering does nothing**. It slides on with whatever speed and direction it had when it hit the ice (and the ice even keeps it gliding a little), and a **SLIP!** pops up. So line up your run before you reach it. Hopping still works, so you can jump across it. Put one just before a gap, a gutter cut or a bend, and rivals have to aim early or slide straight into trouble.

Nothing on it moves, so it works the same in online games. How slippery it is lives at the top of `scripts/ice_patch.gd` (`GLIDE` for the extra slide, `SLIDE_OFF` for how long steering stays off after you leave the ice).

### Cannon

![Two Cannons on the lane: the near one has a pink marble peeking out of its barrel with the fuse lit, the far one is aimed at the side wall](docs/cannon.png)

The **Cannon** is a new piece: a stubby blue circus cannon on a little wooden cart. Roll into it and it swallows your marble with a **GULP!**. The fuse fizzes for just under a second while your marble peeks out of the barrel, then **BOOM!** you're fired up and away, the way the cannon points. Turn it with the rotate key to aim (the arrow under your cursor shows which way):

- **Down the lane** it's a flying shortcut, about 6 or 7 m through the air. On a bend, "straight ahead" may not be where the track goes!
- **Sideways** it shoots marbles clean over the wall. If it's yours and a rival gets fired off, you get the **TRAPPED!** point, however long they take to fall.

It holds one marble at a time, and each marble can be fired once per frame by the same cannon. After that, or while it's busy with someone else, it's just a solid lump to steer round. Online, the host does the firing and everyone sees the fuse and the BOOM!.

The settings are at the top of `scripts/cannon.gd`: `FUSE_TIME` for the wait, `POWER` for how far it fires and `POWER_UP` for how high.

### Corkscrew

![A Corkscrew: the track spirals down and passes under itself, with posts moved out beside the lower track](docs/corkscrew.png)

The **Corkscrew** track card adds a whole spiral to the track. Marbles turn right round, 360 degrees, dropping about 6 m on the way, and come out heading the same way they went in, but on a lower track that runs **under** the bridge they just rolled over. It adds about 38 m of track, so it's a big card: it only fits where the spiral has room.

Normally two parts of a track must stay well apart (7.5 m, seen from above). Track cards are now allowed to stack one part on top of another, as long as the top one is at least **5 m** higher. That leaves room for the walls, a hop and even the Pendulum (the tallest piece, about 3 m) on the track underneath. Under a bridge, the support posts would poke through the lower track, so they move out past the wall with a beam under the floor, or go away if there's no room. A marble that hops over the upper wall at the wrong moment can drop onto the track below: a risky shortcut, and it's on purpose.

The shape is `corkscrew()` in `scripts/track_gen.gd` (`CORKSCREW_RADIUS` makes it wider or tighter, `CORKSCREW_GRADE` steeper or gentler, and `OVERPASS` is the gap needed under a bridge). The posts are worked out in `support_top()` in `scripts/track.gd`.

### Time trial

On the hub's practice run, the clock starts as your marble rolls away from the top pad and stops at the bottom; a little timer shows at the top of the screen, with your best time next to it. Falling off (or taking a shortcut) cancels the run. Your best time is saved in your profile, and the **RUN RECORDS** board beside the bottom of the run shows the fastest. A new best gets a "NEW BEST RUN!" message and confetti. The code is in `scripts/time_trial.gd`.

**Ghost:** the fastest run ever on this computer is recorded, and whenever someone starts a run a see-through blue **ghost marble** (with a tag like "GHOST P1 6.02s") races down beside them, replaying that run, so you can see exactly where you're winning or losing time. Beat it and your run becomes the new ghost. It's saved in `user://ghost_run.cfg` (delete that file to clear it). On an online island the ghost is the host's fastest run (guests' runs count too), and everyone sees it race. A guest's own ghost file is left alone and comes back when they play on their own island again.

### Hopping and gaps

While rolling, tap your place key (E for P1, Enter for P2) to hop. Hops are forgiving: one pressed a split second after rolling off an edge still works, and one pressed just before landing happens the moment you touch down. While your marble is in the air a soft round shadow sits right under it, so you can see where it'll land. The ball squashes when it lands and stretches when it hops (just the picture, not the physics). It's a small hop, about 0.8 m, which is just enough to clear the 0.7 m side walls if you want to jump off or cut a corner, and only works when your marble is touching the floor, so you can't fly. Hop just before a **gap** in the track to clear it. Miss, and your marble falls in and is out for the frame, just like flying off the edge. A random track has at most one gap. Fast marbles can sometimes fly a gap without hopping. You can also hop over small pieces like gutter cuts and carpet strips.

### Bots

Pick **BOT SKILL** on the Play page (or in the online lobby): **Easy**, **Normal**, **Hard** or **Expert**. Better bots steer tighter, lean forward harder so they roll faster, hardly ever miss a hop, spot more of the pieces in their way, decide quicker, and drop their pieces right where the marbles roll. The levels are a little table at the top of `scripts/bot.gd` if you want to tune them.

Bots fill empty seats and play by the same rules as people: they wander over to a card in the draft and grab it, slide their piece somewhere down the track and drop it, then roll down the middle of the lane, leaning forward and hopping gaps. They steer round pieces they spot (posts, rails, magnets, gutter cuts and so on), but they don't spot everything, so your traps still work. A bot that gets stuck behind something backs up, goes round it and tries a hop, instead of sitting there until the game rescues it. Tip: `spot` in the skill table is the chance of noticing each piece, so lower it if bots dodge too much. They're good but not perfect (they wobble a little). Each bot gets its own random look, always with eyes. Their code is `scripts/bot.gd`: a bot just answers "which way is my stick, and which buttons did I press?" every frame, exactly like a controller, so the referee treats it like anyone else.

### Online play

![The online page](docs/steam_online.png)

**Over Steam (the easy way).** Needs the GodotSteam plugin and Steam running; see [docs/STEAM.md](docs/STEAM.md).

1. One person picks **ONLINE → HOST ON STEAM**. The game makes a friends-only Steam lobby.
2. In the **LOBBY**, **INVITE STEAM FRIENDS** opens Steam's friends list to send invites. Friends accept the invite, or pick **Join Game** on the host in their Steam friends list. If their game isn't open, Steam starts it and drops them straight into the lobby.
3. Everyone lands on the host's **island** with their name over their marble (the one picked in the closet, else their Steam name), and can roll around, open crates, dress up in the closet and bet on the derby together.
4. When you're ready, roll through the **PLAY** arch. Your tag says **READY** (roll through again to take it back). When everyone is ready, a 3-second countdown starts the match. The host can also press **Esc → START NOW**.
5. After the match, everyone goes back to the island, and friends can join again.

![Friends on the host's island, with the lobby open](docs/online_island.png)

**Esc** on the island opens the lobby: the host can invite friends, add bots and pick the number of frames there.

There's no port forwarding: Steam connects everyone through its own relay network, and nobody sees anyone else's address. Steam play uses `scripts/steam_service.gd`; the App ID is in `scripts/steam_config.gd`.

**By address (works without Steam).**

1. One person picks **ONLINE → HOST BY ADDRESS**. Their computer runs the game.
2. Everyone else picks **ONLINE**, types the host's address and picks **JOIN**. On the same Wi-Fi that's the host's local address (like `192.168.1.20`); over the internet it's the host's public address. To test on one computer, open the game twice and join `127.0.0.1`.
3. Everyone lands on the host's island and readies up, the same as over Steam.

How it works: the host's computer runs the whole game (physics, pins, scoring and the bots). Everyone else's game sends only their stick and button presses to the host and shows what the host sends back about 30 times a second, so everyone sees the same pins fall and nobody can cheat by changing their own copy. Online, each computer plays with the Player 1 keys or the first controller.

- By address, the game uses **port 24680 (UDP)**. Over the internet, the host has to forward that port to their computer in their router's settings ("port forwarding"). You can also type `address:port` to join a different port.
- If someone leaves mid-match, a bot takes over their seat and the match carries on. If the host leaves, the match ends for everyone.
- People can't join a match that has already started (they can join once everyone's back on the island), and retrying a frame is turned off online.
- On the island the host runs the physics too. Each guest opens their closet and crates on their own screen; the new look shows up for everyone when they close it.
- **Biplane, ghost and run board online.** Anyone on the island can fly the biplane, guests too: everyone sees the plane, who's in it, the glowing SKY RINGS and the gold arrow, and a guest who clears a lap gets the 20 coins on their own computer. The TIME TRIAL clock and the ghost show for everyone. A guest's run is timed by the host and saved as their best on their own computer, and the **RUN RECORDS** board shows the best run of everyone on the island (with Steam names), so you can race your friends' times.
- **SKEE-JUMP online.** Guests can play SKEE-JUMP too. The host's game watches where every ball lands and tells everyone, so all players see the 100!! pop-ups and the machine's scoreboard. A guest's coins, best score and the Perfect 300 achievement land on their own computer, and the **HIGH SCORES** board shows everyone's best game.
- The networking is in `scripts/net.gd`; `main.gd` decides what to send and does what the host says. Steam and an address only differ in how the connection is made: everything after that is the same code.

### Achievements

![The achievements page](docs/achievements.png)

24 achievements, from finishing your first frame to pulling the Golden Ball. **ACHIEVEMENTS** on the title screen shows them all, with progress on counting ones (like 212 / 500 pins). Unlocking one pops up a badge in the corner. They belong to the computer (one Steam account), so any person playing here can earn them, but bots can't, and online each computer earns its own.

Three of them are about the newer toys:

![Loop the Loop, Ace Pilot and Ghostbuster badges](docs/ring_loop_achievements.png)

- **Loop the Loop:** go all the way round a Loop-de-Loop piece in a match (in over the top and out the other side).
- **Ace Pilot:** fly a SKY RINGS lap with the biplane in under 20 seconds. A lap without the boost takes about 26, so boost on the straights and ease off for the turns (boosting through a turn swings you wide of the ring).
- **Ghostbuster:** finish a TIME TRIAL run a whole second faster than the ghost (your old best run).

Online, the host spots these for guests too (a guest's marble looping in a match, a guest's SKY RINGS lap or TIME TRIAL run) and tells the guest's computer to unlock it there.

They're saved on this computer (`user://achievements.cfg`) and sent to Steam whenever Steam is running, including any you earned while it wasn't. With the test App ID (480) Steam doesn't know them yet; [docs/STEAM.md](docs/STEAM.md) has the list to add on the Steamworks site.

![The achievement badges](docs/achievement_icons.png)

The badges are drawn in code (`scripts/achievement_icon.gd`). `steam/achievements/` has every one as a 256 x 256 PNG, in colour and grey (locked), ready to upload to Steam. To redraw them after a change, run `godot --script res://tools/make_achievement_icons.gd` (not headless). The list itself is `LIST` in `scripts/achievements.gd`.

### Career stats

![The CAREER STATS page](docs/career_stats.png)

On the title screen, **ACHIEVEMENTS > CAREER STATS** shows everyone's lifetime totals side by side, one column for each player (P1 to P4, in their marble colour): **MATCHES** played, **WINS** (clear first place with at least two players), **FRAMES**, **PINS**, **STRIKES**, **KNOCKOUTS** (rivals you bumped off), **TRAPS** (TRAPPED! points), **FALLS** (times your own marble fell off) and **BEST MATCH** (your highest match score). The best number in each row is gold, so you can see who's ahead at a glance.

They count for the people playing at this computer (bots don't count), in normal matches and the daily challenge, and they're saved with each seat's coins and looks (`user://profiles.cfg`). Online, your games count for P1 on your own computer. The list is `STATS` at the top of `scripts/profiles.gd`.

### Recent matches

![The RECENT MATCHES page](docs/recent_matches.png)

On the CAREER STATS page, **RECENT MATCHES** lists the last 10 matches finished on this computer, newest first. Each row says when the match ended, how many frames it had and whether it was a DAILY or ONLINE game, then everyone who played from first place to last, in their marble colour with their score. The winner's score is gold with WIN beside it (a tie or a one-player game has no winner). Bots and online friends are in it too, under the names they had.

It's handy for settling "who won last night?" with friends. The list is saved with the profiles (`user://profiles.cfg`); how many it keeps is `HISTORY_MAX` at the top of `scripts/profiles.gd`.

### The closet

![The closet](docs/closet.png)

Roll onto the CUSTOMIZE plate on the hub and the closet fills the screen. Your marble spins on a pedestal on the left; on the right are five tabs, **HATS**, **EYES**, **COLOR**, **STYLE** and **TRAIL**, each a grid of cards with a little picture of the look, plus a **NAME** tab for your player name (see [Player names](#player-names)). Your coins are in the top right corner.

- Move with your lean keys or stick. Up from the top row reaches the tabs, and pushing past the left or right edge of the grid flips to the next tab.
- Whatever you highlight is tried on the big marble straight away, even if you don't own it yet.
- Your place key (E for P1, A on a controller) wears a look you own. Locked looks are dark with a padlock: they only come from loot crates.
- The coloured strip under each card is its rarity: grey Common, blue Rare, purple Epic, gold Legendary.
- Your turn key (Q for P1, B on a controller) closes the closet and rolls you off the plate.

What's in it: 17 hats (party hat, beanie, ball cap, traffic cone, top hat, cowboy hat, chef hat, bunny ears, flower crown, propeller cap, pirate hat, viking helmet, rubber duck, wizard hat, crown and halo), 13 ball colours, 9 styles (Gloss, Stripes, Checkers, Chrome, Swirl, Neon, Glass, Lava, Galaxy) 5 trails (Ribbon, Sparkles, Bubbles, Flame, Rainbow) and 13 pairs of eyes. Everyone starts with no hat, four colours, Gloss, the Ribbon trail, and Classic eyes, Dots or no eyes at all.

### Player names

![The NAME tab in the closet](docs/player_names.png)

The closet's sixth tab, **NAME**, lets each player pick a name instead of P1, P2 and so on, old arcade high-score style: six letter boxes, **up/down** changes the letter (A to Z, then 0 to 9, then a blank), **left/right** moves between boxes, and your place key saves and steps to the next box. Letters are also saved as you go. Pushing left past the first box (or right past the last) goes to the next tab, like the card grid.

Your name then shows everywhere your P1 used to: the score chips, scoreboard, points bars, draft pointers, owner flags, TRAPPED BY ...!, coins, awards and podium screens, your name tag on the island, your Golden Ball Trophy plaque, the RUN RECORDS and SKEE-JUMP boards and the CAREER STATS headings. Leave every box blank to go back to P1. Bots keep their BOT names (and nobody can call themselves BOT or BOT2, to avoid mix-ups). Names are saved with each seat's coins and looks (`user://profiles.cfg`); the rules are `NAME_LEN` and `NAME_CHARS` at the top of `scripts/profiles.gd`.

**Online too.** When you host or join, your computer sends the name from your closet (seat 1's) along with your look, and the host passes everyone's names round in the lobby, so every screen shows the same names on the scoreboard, draft, flags and so on. Rename in the closet while you're on the island and everyone sees the new name. The lobby list shows your name next to your Steam name, and the island name tags and boards use your picked name first, then your Steam name, then P1 to P4. If two friends both pick the same name, the second one shows as their seat (P2, P3...) during the match so nobody gets mixed up. The host tidies every name it receives with the same rules, so nobody can sneak in a long or odd one. The code is `send_pname`, `pname_of` and `label_of` in `scripts/net.gd`.

### Eyes

![Marbles with eyes](docs/eyes.png)

Every marble wears a pair of eyes by default. They sit in the ball's two finger holes, like eyes peeking out of sockets, and the thumb hole below is the mouth (it gasps when the marble winces). With no eyes, the plain finger holes show instead. They sit on the front of the ball and stay turned toward the camera (leaning a little toward where the marble is heading) while the marble rolls underneath, the same way hats do. They blink every few seconds (sometimes a quick double blink), and they **squeeze shut in a wince** when the marble is knocked by another marble, hits a bumper or lands hard. Googly eyes' pupils wobble as the marble moves.

The eyes: Classic, Dots and None (everyone has these), Googly, Sleepy and Happy (Common), Grumpy, Sparkly and Cyclops (Rare), Shades and Robot visor (Epic), Heart eyes and Star eyes (Legendary). They're in loot crates like every other look. Eye shapes are built in `scripts/eyes.gd`; to add a pair, add it to `EYES` in `scripts/cosmetics.gd` and a branch in `EyeRig.setup()`.

### Loot crates

![Opening a loot crate](docs/crate.png)

Every other look is won from loot crates at the casino. A crate costs **100 coins**. The lid pops and a reel of prizes spins past a gold marker, slowing down until it stops on what you won, then the prize card shows. The tiles are edged in their rarity colour, so you can see the rare ones fly past:

| Prize | Chance |
| --- | --- |
| A look: Common / Rare / Epic / Legendary | 46.2% / 23.5% / 10.9% / 3.4% |
| A pile of coins (50 to 200) | 15% |
| **Golden Ball Trophy** (ultra rare) | 1% |

A look you already own pays coins back instead (25 for Common up to 150 for Legendary). The Golden Ball Trophy isn't worn: it stands on your hub. The odds are shown on the crate screen, and live in `scripts/loot_crates.gd` if you want to tune them.

- **Coins:** you get 1 coin per pin you knock down and 1 per bonus point (race, sweep, knock-outs, traps) each frame. At the end of a match you get a prize for where you finished (1st +50, 2nd +30, 3rd +15, 4th +5) and +10 just for finishing. The **COINS EARNED** screen after the podium shows the whole breakdown. The amounts are at the top of `scripts/profiles.gd`. New players start with 150, enough for one crate. The Ball Derby is another way to win (or lose) coins. Coins and looks are saved on this computer for each player seat (P1, P2 and so on). Bots don't earn coins. Online, your coins and looks are the ones on your own computer (P1's).
- Looks and rarities live in `scripts/cosmetics.gd`, hat shapes in `scripts/hats.gd`, and coin amounts in `scripts/profiles.gd`.

### Match awards

![The match awards](docs/match_awards.png)

When the last frame is scored, a **MATCH AWARDS** screen comes up before the podium. Gold medals pop in one at a time, each with the winner's name in their colour:

- **STRIKE KING**: most strikes in the match.
- **PIN CRUSHER**: most pins knocked down in a single roll.
- **SPEED DEMON**: the fastest marble from the start gate to the pins.
- **DEMOLITION**: most placed pieces blown up with bombs.
- **TRAPPER**: most rival marbles trapped off the track (see TRAPPED! points).

An award only shows if someone earned it (no strikes, no STRIKE KING), and players who tie share it. If nobody earned anything, the game goes straight to the podium. The screen moves on by itself after a few seconds, or **press any key or button to skip it**. Hold Tab to peek at the scores. Online, the host works the awards out and everyone sees the same ones.

The rules are in `scripts/match_awards.gd`. To add a new award, add a line to `AWARDS` at the top, a counter for it, and a few words for its number in `_detail()`.

### The podium

When the match ends (after the match awards), the game cuts to a **FINAL STANDINGS** stage of its own: a dark room like the back of an old bowling alley, with a velvet curtain, a marquee of light bulbs, spotlights and two giant pins. The balls drop in one at a time, last place first: fourth lands in a trash can and shakes its head, then third, second, and finally the winner, who gets a gold medal hanging low on the front and a burst of confetti. After a few seconds the **COINS EARNED** screen shows what everyone won (hold Tab for the scores). It's built in `scripts/podium.gd`.

### STRIKE!

If a single player knocks down every pin in a frame on their own, a big **STRIKE!** in their colour bursts onto the middle of the screen before the scores come in. If the pins were shared between players, there's no banner.

### Strike replay

![The slow-motion strike replay](docs/strike_replay.png)

Before the STRIKE! banner, the game shows the strike again in **slow motion** from a low camera beside the pins. Black cinema bars slide in with a blinking red **REPLAY** tag, and a red line along the bottom shows how far through it is. It starts just before the first pin is hit, slows right down for the crash, and ends just after the last pin falls (about 5 seconds). **Press any key or button to skip it.** Then the STRIKE! banner and the scores carry on as usual.

How it works: while the marbles roll, `scripts/strike_replay.gd` notes where every marble and pin is, 60 times a second, keeping the last 8 seconds. For the replay it freezes everything and moves each piece back through those spots, blending smoothly between them, then puts everything exactly where the roll ended. Nothing is re-simulated, so the replay always matches what really happened. Placing a track card stands a new set of pins, so the recording starts again with those.

Switch it off in **Settings > STRIKE REPLAY**.

**Online, everyone watches it together.** The host's computer plays the replay and sends every marble and pin position to the guests, about 30 times a second (the same way it sends the roll itself), so all screens show the same slow-motion crash with the same bars and red line. The host's STRIKE REPLAY setting decides whether it plays. Only the host can skip it (that skips it for everyone), and guests see "The host can skip" on the bar instead.

The scoreboard then pops in and counts each player's new points up into their total one row at a time, with a "+N" flying off and the leader marked with a star, while the points breakdown bars underneath grow in (see below).

### Photo mode

![Photo mode, flying low beside the marbles mid-roll](docs/photo_mode.png)

Pause any moment (**Esc**, or **Start** on a controller) and pick **PHOTO MODE**. Everything freezes in place, marbles, flying pins, trails and pop words, and the HUD disappears. You get a free camera to fly round and line up a shot, then save it as a picture. Handy for the Steam store page and for sharing funny moments with friends.

| | Keyboard | Controller |
|---|---|---|
| Move | W A S D | left stick |
| Up / down | E / Q | RB / LB |
| Look | arrow keys, or drag with the mouse | right stick |
| Zoom | Z / X, or the mouse wheel | RT / LT |
| Tilt the picture | C / V | d-pad left / right |
| Fly faster | hold Shift | click the left stick |
| **Take the photo** | **Enter** or **P** | **A** |
| Hide the help panel | H | Y |
| Back to where you started | Backspace | X |
| Leave (back to the pause menu) | Esc | B or Start |

Photos are saved as PNG files in a **screenshots** folder in the game's save folder (`user://screenshots`; on Windows that's `%APPDATA%\Godot\app_userdata\<game name>\screenshots`). After taking one, press **O** to open that folder. The help panel hides itself for the picture, and the retro look and ink outlines stay on. The camera can fly up to 60 metres from where you paused, and goes back exactly where it was when you leave. Photo mode isn't in online games, because the game can't freeze for everyone. The code is `scripts/photo_mode.gd`.

### Wild frames

![GIANT PINS: ten huge pins at the end of the lane](docs/giant_pins.png)

![FOG: you only see the lane near you](docs/fog.png)

Every third frame (3, 6, 9) is a **WILD FRAME**: one rule is bent for everyone. Each rule has its own badge (a feather, spring, flame, weight, snowflake, up arrow, little ball, crossed arrows, horseshoe magnet, gusts, a big pin beside a little one or fog bands, drawn in `scripts/wild_icon.gd`). It's announced with a big spinning badge and banner when the draft starts, a tag with the badge under the frame number all frame, and a soft glow round the screen edge in the rule's colour. The scoreboard marks wild frames with their badge (a "?" until they're played), and the results say "NEXT UP: A WILD FRAME!" the frame before one. The rules: LOW GRAVITY, SUPER BOUNCY, TURBO, HEAVY BALLS, ICE RINK, BIG HOPS, **TINY BALLS** (half-size marbles that slip through gaps between pieces), **REVERSE STEER** (left is right and right is left; bots know the trick), **MAGNET MANIA** (every marble pulls on the others when they're close) **WINDY** (a gusty side wind that swings left and right), **GIANT PINS** (a rack of 10 pins twice the size, spread over the same deck; each is worth 3 points, so knocking them all down is still about the same score, and still a strike) and **FOG** (thick fog rolls in for the countdown and the roll, so you only see the lane near your marble; it clears for the scoreboard and the build, so you can still see where to put your pieces). Online, every computer gets the same rule. Switch them off in **Settings > WILD FRAMES**. To add a rule, add it to `LIST` in `scripts/wild_frames.gd` and a branch in `apply()` (or, for a rule that changes the world rather than the marbles, add it to `WORLD_RULES` like GIANT PINS (`Rack.giant` in `scripts/rack.gd`) and FOG (`WildFrames.fog()`, run from `_update_fog()` in `scripts/main.gd`)).

### Points breakdown bars

![The scoreboard after frame 3 with the points breakdown bars](docs/points_bars.png)

After each frame the scoreboard has a **THIS FRAME** section under the player rows: one bar per player that grows in coloured chunks, one chunk for each way they scored, so you can see at a glance *why* someone got their points:

| Chunk | Colour | What it's for |
| --- | --- | --- |
| **PINS** | blue | pins your marble knocked down |
| **SWEEP** | gold | the strike / clean sweep bonus for knocking down the last pin |
| **RACE** | green | being 1st, 2nd or 3rd to the pins |
| **KO** | orange | your piece knocked someone's marble out |
| **TRAP** | purple | TRAPPED! points |
| **GOLD** | yellow | knocking down the golden pin |
| **CROWN** | teal | the crown bounty: your piece took the leader out |
| **DOUBLE** | pink | the BIG FINISH: the same points again in the last frame |

The chunks grow in one player after another, in time with the scores counting up, and each one lands with a little shine and a few rock chips (the "pickaxe on rock" feel, no sound). Every chunk's width matches its points, and all bars use the same scale, so a longer bar really means more points. A chunk too thin for its word just shows the number (or nothing), so the writing never spills over. The player's total for the frame is on the right. Names show their PLAYER SYMBOLS shape when that's on. Online, guests see exactly the same bars, because they're drawn from the frame result the host already sends. If a rule ever changes a bonus (or takes it away), its chunk just gets smaller or disappears, and any points the bars don't know about show as a grey **BONUS** chunk, so the bars always add up to the frame score. The code is `scripts/points_bars.gd`.

### Player symbols (colour-blind friendly)

![Player symbols on the marbles and score chips](docs/player_symbols.png)

Turn on **Settings > PLAYER SYMBOLS** and every player gets a shape as well as a colour, so you can tell everyone apart even if some colours look the same to you: **P1 is a circle, P2 a triangle, P3 a square and P4 a cross**. The shape floats over each marble during a match (over its hat too), and shows next to the name on the score chips, the scoreboard rows, the build-phase chips, the draft pointers, the stamp on a grabbed draft card, the coins screen, the match awards and the name tags on the island. The shapes are white with a dark edge, so they read the same on any colour. It's off unless you switch it on, and it's saved with your other settings. Online, everyone sees the same shape for each seat. The shapes are drawn in code in `scripts/player_symbols.gd`; change `SEAT_SHAPES` at the top to swap which seat gets which.

### Placing pieces

Each piece knows its real outline on the floor (worked out from its shape), and the build cursor draws that outline. A piece can't go where it would poke into a wall, another piece or a gap. If you try, it **snaps to the nearest free spot**, and if there's none nearby your chip says why ("HITS THE WALL", "ON ANOTHER PIECE", "OVER A GAP"). The cursor speeds up the longer you hold a direction, and moves the way the camera faces. If a track card reshapes the lane under pieces, they shuffle to fit (or pop if they can't).

### Pieces

Track-altering cards (**TAs** for short) are in the same draft pool as everything else. In the game they're marked **Track Altering**, with a gold badge and gold name on their cards. Every crate has at least one TA. They work a little differently from pieces:

- A start line in your colour (a stripe across the floor with a little flag on each wall) marks where the new stretch begins. You only slide it up and down the track, not side to side, and it moves a metre at a time.
- The new stretch shows as a see-through **gold** piece of track, walls and all, with white arrows showing which way marbles will roll. It gently pulses until you drop it.
- **Red** means danger: a gap's hole, walls a Wall Breaker will knock off, or the sides a Narrow Bridge takes away.
- A **dotted white line** shows where the rest of the track will swing to after the new stretch.
- For bends, hairpins and S-Bends, your rotate key flips the turn between **LEFT** and **RIGHT**. The floating label and your chip at the bottom of the screen say which way it's set.
- If the new shape would run into the track or the pin deck, the whole preview (and your start line) turns red and the label says **WON'T FIT HERE**. Slide it somewhere else.
- When you drop it, the changed stretch glows for a moment so everyone can see what happened.

Pieces further down the track move with it, and the pins move to the new end.

| Piece | What it does |
| --- | --- |
| Bumper post | Round post that kicks marbles sideways |
| Angled rail | Short wall that turns a marble 45 degrees |
| Ramp jump | Launches a marble into the air |
| Carpet strip | Drains speed from anything rolling over it |
| Booster pad | Fires a marble the way its arrow points (rotate it to aim) |
| Spinner | A paddle that never stops turning and swats marbles around |
| Gutter cut | A hole: fall in and your frame is over. Whoever placed it gets +2 |
| Curve wall | Curved wall that swings marbles across the lane |
| Ledge | Ramp up onto a ledge, then a sudden drop |
| Hump | Smooth hill across the lane that tosses marbles up |
| Washboard | Row of little bumps that make marbles hop and skid |
| Tilt table | A square of lane that rocks side to side |
| TA: Track Bend | Changes the track itself: adds a bend, left or right (rotate key flips it) |
| TA: Cliff Drop | Changes the track itself: adds a steep drop |
| TA: Hairpin | Changes the track itself: adds a tight U-turn, left or right (rotate key flips it) |
| TA: Gap Jump | Changes the track itself: adds a short gap that marbles have to hop over |
| Teleporter | Placed in two parts: drop the blue entry, then the orange exit (its arrow is the way marbles come out). A marble that rolls onto the entry pops out of the exit at the same speed. Each marble can use it once per frame |
| Wind Fan | A big fan that blows any marble in front of it the way it faces. It starts blowing across the track; turn it to blow marbles toward a wall, off an open edge, or down the track |
| TA: Wall Breaker | Takes the side walls off 10 m of track from where you drop it, without changing its shape. The walls that will go show red while you place it |
| TA: S-Bend | Changes the track itself: adds a wiggle, left then right (rotate key flips it to right then left) |
| TA: Narrow Bridge | Changes the track itself: adds a 9 m plank under 2 m wide with no walls. Steady marbles make it across; wobbly ones fall off. Pieces can't be placed on it |
| Pop Bumper | A pinball bumper. Touch it and it throws you away from its middle, hard, any direction (even back up the lane), with a POP! |
| Pendulum | A heavy bowling ball swinging side to side across the lane from a little gantry. Time your run or get batted sideways |
| Magnet | Drags marbles toward its middle. Fast ones whip round it and fly off at a new angle; slow ones get stuck circling for a moment |
| Bounce Pad | A trampoline in the lane: springs marbles up about 2 m with a BOING!, keeping their speed. It's **aimed**: the mat leans the way its arrow points and flings marbles that way too, so turn it (rotate key) to send marbles straight on for a long jump, or sideways across the lane (or off it) |
| Loop-de-Loop | A full vertical loop. Two angled rails funnel marbles into the way in, a booster gives them the speed to go round upside down (WHEEE!), and they come out on the other half of the piece, so the loop never runs into itself. Marbles that miss the funnel bump its posts |
| TA: Oil Slick | Adds 10 m of freshly oiled lane with almost no grip (rainbow sheen). Steering barely works, so you keep whatever line you came in on |
| TA: Zig-Zag | Adds three quick bends: left, right, left (rotate key flips it) |
| TA: Rollercoaster Hill | Adds a climb then a steep drop. Slow marbles may roll back and need a push |
| TA: Corkscrew | Adds a full spiral, left or right (rotate key flips it): the track turns all the way round, dropping about 6 m as it goes, and comes out **underneath** where it went in. See [Corkscrew](#corkscrew) |
| Trapdoor | Two doors in the lane that drop open every few seconds (amber lamps warn first, red means open). Fall in and your frame is over. Whoever placed it gets +2. See [Trapdoor](#trapdoor) |
| Boxing Glove | A spring-loaded glove that winds up (amber lamp) and punches marbles sideways across its striped strip every few seconds. Turn it to aim the punch. See [Boxing Glove](#boxing-glove) |
| Ice Patch | A slippery sheet of ice: no steering while you're on it, you just slide the way you were going. Hop to get across. See [Ice Patch](#ice-patch) |
| Cannon | Swallows a marble that rolls into it, then fires it high through the air the way it points. Turn it to aim. One marble at a time, one shot each per frame. See [Cannon](#cannon) |
| Bomb (item) | Drop it on the lane to blow up every piece inside the red circle. It doesn't stay |

![The pieces in their painted-toy finish](docs/pieces.png)

Every piece is painted like a wooden toy: candy-striped bumpers, chevrons pointing the way a booster or ramp pushes you, checks on the tilt table, wood grain on the spinner hub, hazard stripes on drops and holes. The paint is one shader (`shaders/toy_paint.gdshader`) and each piece's colours and pattern are a short entry in the `STYLES` list in `scripts/piece_style.gd`, so restyling a piece is just changing a few numbers there.

## How to play it

1. **Install Godot.** Download **Godot 4.4 or newer, the standard version** (not ".NET") from <https://godotengine.org/download>. On Windows it's a zip file: unzip it anywhere and double-click the `Godot_v4...exe` inside. There's no installer.
2. **Download this project.** On the GitHub page for this repository, click the green **Code** button, then **Download ZIP**. Unzip it somewhere you'll find it again, like your Documents folder.
   - To test a branch that isn't merged yet, first pick it in the branch menu (top left of the file list, it says `main`), then click **Code → Download ZIP**.
3. **Open it in Godot.** In the Godot Project Manager, click **Import**, browse into the unzipped folder, pick the `project.godot` file, and click **Import & Edit**. The first open takes a few seconds while Godot prepares the files.
4. **Press Play.** Click the ▶ button at the top right of the editor (or press **F5**). The game opens in its own window.

## Controls

Player 1's hop / place / grab key is **Space** (E still works too). Everything works with the keyboard or controllers, and the **Controls** page in the menu shows a drawn keyboard and controller with every binding. Players 3 and 4 use I J K L (U, O) and the number pad (8 4 5 6, 7, 9).

| | Player 1 keys | Player 2 keys | Controller |
| --- | --- | --- | --- |
| Menus: move / pick / back | W S or arrows / E or Enter / Esc | | D-pad or left stick / A / B |
| Closet: browse / wear / close | W A S D / Space / Q | Arrows / Enter / Right Shift | D-pad or stick / A / B |
| Loot crate: open / leave | Space / Q | Enter / Right Shift | A / B |
| Blackjack: wager / deal or hit / stand or leave | W S / Space / Q | Up Down / Enter / Right Shift | Stick / A / B or X |
| Bar: pick drink / order / leave | A D / Space / Q | Left Right / Enter / Right Shift | Stick / A / B or X |
| Draft: move pointer / grab | W A S D / Space | Arrows / Enter | Left stick / A |
| Build: move / rotate (flip for track cards) / place | W A S D / Q / Space | Arrow keys / Right Shift / Enter | Left stick / X or RB / A |
| Roll: lean / hop | W A S D / Space | Arrow keys / Enter | Left stick (analog) / A |
| Quick reaction (draft, build, roll) | F (P3 P, P4 Num +) | / | Flick the right stick |
| Hub: roll / hop / leave a plate | W A S D / Space / Q | Arrows / Enter / Right Shift | Left stick / A / B or X |
| Hub: turn the camera | Z / X, or hold the right mouse button and drag; mouse wheel to zoom | | Right stick |
| Photo mode: fly / up-down / look / take photo / leave | W A S D / E Q / arrows or mouse drag / Enter or P / Esc | | Left stick / RB LB / right stick / A / B |

**Controllers:** controller 1 plays as P1, controller 2 as P2, and so on, in the order they were plugged in. You can switch between keys and controller at any time, and the hints at the bottom of the screen show whichever you used last. Controllers give a little buzz on hard landings, crashes, falls and strikes (Settings > RUMBLE turns it off).

| Key | What it does |
| --- | --- |
| **Space** (controller **Y**) | Start the match / go to the next frame |
| **Tab** (hold) (controller **Back**, hold) | Show the scoreboard |
| **R** | Re-roll this frame on the same lane |
| **C** | Turn marble-vs-marble collision on or off |
| **V** (controller **LB**) | Switch between the follow camera and an overhead view |
| **Esc** (controller **Start**) | Pause menu (resume, retry the frame, photo mode, settings, or quit to the title screen) |

## Art direction (work in progress)

The look is **toy diorama** with a **retro bowling alley** finish: soft, matte, low-poly shapes like painted wooden toys, seen through warm 70s film. The hub floats in a sunny sky with puffy 3D clouds (`scripts/art_style.gd`).

- **Retro look** (`scripts/retro_filter.gd`, `shaders/retro_screen.gdshader`): a screen filter under the HUD. LOUNGE (the default) gives amber highlights, purple shadows, dark corners and a little film grain; ARCADE adds faint CRT scanlines and colour fringing; OFF is the plain picture. Every effect has its own strength at the top of the shader.
- **Marquee lights** (`shaders/marquee_lights.gdshader`): chase-light bulbs along the top of the track walls, like an old alley sign. They chase toward the pins, so they also show which way to roll.
- **Retro sign title** (`scripts/retro_title.gd`): the title's bobbing letters on stacked orange, red and purple stripe shadows, and the matching three-stripe trim on menus and draft cards.
- **Comic pop words** (`scripts/pop_text.gd`): POP!, BOING!, THUD!, WHOOSH! (boosters), ZAP! (teleporters), GUTTER!, BONK! (big marble crashes), WHACK! (pendulums and spinners), POW! (boxing gloves) and WHEEE! (the Loop-de-Loop) pop out of the world. A marble that falls off the track gets a word for the world it lands in: SPLASH! at the beach, KER-SPLAT! in the city, FIZZLE! in the caves, FLUMP! in the snow and POOF! in the clouds (`fall_word()` in each `scripts/arena/` file). `PopText.spawn(node, where, "TEXT", colour)` adds one anywhere.

- **Ink outlines** (`shaders/ink_outline.gdshader`): thin dark outlines round shapes and creases, like a hand-inked cartoon, fading out in the distance.
- **Graphics setting** (`ArtStyle.quality`): HIGH adds soft shadows in corners (ambient occlusion), glow, sharp far shadows and the smoothest edges; MEDIUM keeps glow, shorter shadows and lighter edge smoothing; LOW turns shadows, outlines and edge smoothing off for older laptops. Until you pick a level yourself, the game steps it down once if your computer is struggling (under 40 frames a second for a few seconds) and tells you.
- **Texture slots** (`scripts/texture_slots.gd`): empty spots for hand-made pictures on the lane, pieces, scenery, marbles and hub grass. Drop a file with the right name into `assets/textures/` and it shows up. What to make: [assets/textures/README.md](assets/textures/README.md).

![The ARCADE retro look](docs/big-update/arcade.jpg)

### Your own models (Blender)

You can swap the game's built-in shapes for models you make in Blender. Export a `.glb` to `assets/models/pin/pin.glb` and every bowling pin uses it (delete the file to get the built-in pin back). Step-by-step beginner guide, sizes, and where to find human-made textures you're allowed to use: [docs/BLENDER.md](docs/BLENDER.md). Credits for outside assets go in [assets/CREDITS.md](assets/CREDITS.md).

### Match worlds

Every match also gets a random track width (between 4.2 and 6.6 m, see `TRACK_WIDTHS` in `scripts/main.gd`), so no two starts feel the same. Every match picks one of five worlds at random for the scenery round the track: its own sky, ground, lighting, track colours and moving details. Online, the host picks and everyone sees the same one.

| World | What's there | File |
| --- | --- | --- |
| Beach island | Turquoise sea, palm islands with huts and a pier, a lighthouse with a turning beam, sailboats, a smoking volcano, gulls | `scripts/arena/arena_beach.gd` |
| City | Sunset city blocks with lit windows, roads, parks, neon billboards, traffic | `scripts/arena/arena_city.gd` |
| Crystal caverns | Dark cave with glowing gem clusters, cracks and pools, stalactites, mushrooms, mine carts on rails | `scripts/arena/arena_caves.gd` |
| Frosty village | Cottages with lit windows and chimney smoke, a church, a frozen pond with skating marbles, snowmen, falling snow | `scripts/arena/arena_snow.gd` |
| Cloud kingdom | Floating castle islands, a golden palace, rainbows, balloons, sparkles | `scripts/arena/arena_clouds.gd` |

To always get one world while you work on it, click the **Main** node in `scenes/main.tscn` and set **Force Theme**. The shared helpers are in `scripts/arena/arena.gd`, and `scripts/arena/mesh_batch.gd` merges lots of little shapes into one mesh so a big scene stays fast.

### The bowling end

The track finishes in a bowling alley: a maple lane with arrows, gutters either side, the pin pit with a curtain behind it, and a ball return. Marbles that drop into the pit roll back out along the return rail to the rack at the side, like bowling balls. It's built in `scripts/ball_return.gd`.

## Scoring

| Event | Points |
| --- | --- |
| Each pin your marble knocks down (a chain reaction counts for whoever started it) | 1 |
| Clean sweep: you knock down the last pin standing | +5 |
| Golden pin: you knock down the gold one (a Settings switch) | +3 |
| Crown bounty: your piece takes out the leader (a Settings switch) | +2 |
| Big Finish: the last frame of a match (a Settings switch) | everything x2 |
| First / second / third marble to reach the pins (yellow line) | +3 / +2 / +1 |
| Your piece knocks another player's marble out (gutter cut or trapdoor) | +2 |

If every marble reaches the pins, nobody gets the race bonus. **TOO EASY!** (a Settings switch, on to start with): if every marble reaches the pins and every pin falls too, nobody gets the sweep bonus either. If no marble reaches the pins in 30 seconds, nobody scores that frame.

## Tuning the feel

Most numbers you'll want to tweak are editable in the Godot editor without touching code. Click a node, then change the value in the **Inspector** panel on the right.

| What | Where | Setting |
| --- | --- | --- |
| Rescuing stuck marbles | `scenes/main.tscn`, `Main` node | Stuck Time, Rescue Time |
| Steering strength | `scenes/marble.tscn`, root node | Lean Side Force, Lean Forward Force |
| How snappy steering feels | `scenes/marble.tscn`, root node | Lean Attack (how fast a lean builds up), Lean Release (how fast it dies away), Counter Steer Boost (extra push when you steer against a slide), Spin Assist (how quickly the ball's spin catches up with where it's going, so it grips instead of skidding when you turn back; 0 turns it off). Turning from full speed one way to rolling the other way takes about 0.8 s |
| Who the camera follows | `scenes/main.tscn`, `Main` node | Camera Follow: All Marbles keeps every rolling marble in shot; One Marble follows only Camera Player's marble. Camera Shake sets how hard crashes shake the screen |
| How far the camera may pull back | `scenes/main.tscn`, `Camera` node | Frame Margin, Max Zoom, Zoom Out Speed, Zoom In Speed |
| How heavy the marble is | `scenes/marble.tscn`, root node | Mass (heavier scatters pins harder) |
| Bumper kick | `scenes/marble.tscn`, root node | Bumper Kick |
| Hop height and how often | `scenes/marble.tscn`, root node | Hop Speed, Hop Cooldown |
| How big pieces are | `scripts/piece_catalog.gd` | `PIECE_SCALE` (1.4). If you change it, scale each piece's `radius` the same way |
| Wind strength | `scripts/wind_fan.gd` | `push` |
| How long a Wall Breaker stretch is | `scripts/piece_catalog.gd` | `OPEN_LENGTH` |
| Lanterns and the START / FINISH gates | `scenes/course.tscn`, `Decor` node | Lantern Lights, Lantern Spacing, Arch Height |
| Which world a match is in | `scenes/main.tscn`, `Main` node | Force Theme (random by default) |
| Glow, fog and sunlight | `scenes/main.tscn`, `WorldEnvironment` and `Sun` nodes | Glow, Fog, Light Color |
| Pin weight and wobble | `scenes/pin.tscn`, root node | Mass, Center Of Mass |
| The shape of the track | `scenes/course.tscn`, `Track/Path` node | See "Reshaping the track" below |
| Track width, wall height, how much corners bank | `scenes/course.tscn`, `Track` node | Lane Width, Wall Height, Bank Speed, Max Bank Deg |
| Water colours | `shaders/water.gdshader` | The `uniform` lines at the top |
| Island sky, haze and cloud colours | `scripts/art_style.gd` | The constants at the top |
| A match world's sky, fog and light | `scripts/arena/arena_*.gd` | `make_environment()` and `light_sun()` |
| Players, frames, timers, crate size, collision | `scenes/main.tscn`, `Main` node | Player Count, Frames Per Match, Draft Time, Build Time, Crate Extra, Roll Time Limit, Marbles Collide |
| Build area and how close pieces can go | `scenes/course.tscn`, `Track/Placed` node | Half Width, Top Z, End Margin, Overlap Allowed |
| Build cursor speed and rotate step | `scenes/main.tscn`, `Main` node | Cursor Speed, Rotate Step |

### Reshaping the track

Random tracks come from `scripts/track_gen.gd`. To change how they're made, edit the numbers in `_random_segment()` there: how long bends are, how sharply they turn, and how steep drops are.

To play on a track you've drawn yourself instead, click the **Main** node in `scenes/main.tscn` and untick **Random Track**. Then reshape it by dragging points:

1. Open `scenes/course.tscn` and click **Path** (under **Track**) in the Scene panel.
2. Orange dots appear along the track in the 3D view. Drag one and the floor, walls and posts follow it straight away. Drag a dot up or down to make that part steeper or flatter.
3. To add a point, pick the **Add Point** button in the toolbar above the 3D view and click near the track. Use **Delete Point** to remove one.
4. Each point also has little handles. Dragging them changes how sharply the track curves through that point.
5. Keep the last stretch straight and lined up with the pin deck so the pin deck lines up, and keep the slope going downhill everywhere (about 10 to 20 degrees) so marbles never get stuck.

Tight corners send marbles over the wall, which is half the fun, but a corner sharper than about 4 m across will make the walls fold over each other.

### The UI feel: pickaxe on rock

Every button, panel and card has sharp, chipped stone edges with light and shadow facets (drawn in code, no textures). Moving onto a button ticks and glints; pressing it squashes it, sprays rock chips and sparkles, sweeps a shine across it, goes **clink!** and gives the screen a quick jolt (Settings > UI SHAKE). Draft cards, the closet and loot crates join in. The sounds are made in code as placeholders: drop your own `clink.wav`, `shine.wav` and friends into `assets/sounds/ui/` and they're used instead. Full guide: [docs/UI_FEEL.md](docs/UI_FEEL.md).

### Fonts

Text uses two free fonts, both under the SIL Open Font License (the licence files are in `fonts/`):
- **Righteous** by Astigmatic: the title, buttons, headings, big numbers and every sign in the 3D world. Its rounded retro letters look like an old bowling alley sign. To try another title font, change the one path shared by the `TITLE_FONT` lines (search the scripts for `Righteous-Regular.ttf`).
- **Chakra Petch** SemiBold by the Chakra Petch Project Authors: smaller body text, set for the whole game in `ui/theme.tres`.

## How the project is laid out

```
scenes/
  main.tscn          the game: lane, rack, camera, scoreboard
  course.tscn        the track curve and pin deck
  marble.tscn        a player's marble
  pin.tscn           one bowling pin
  pieces/            every lane piece, one scene each
art/                 your Blender (.blend) files and full-size textures (Godot ignores this folder)
assets/
  models/            exported .glb models the game loads (e.g. models/pin/pin.glb)
  CREDITS.md         who made every outside asset, and its licence
tools/blender/       helper scripts to run inside Blender
scripts/
  main.gd            runs frames and the match (the "referee")
  custom_models.gd   loads your own Blender models in place of the built-in ones
  marble.gd          lean steering and bumper kicks
  pin.gd             knocked-down check, who gets credit, and the pin's shape and face
  label_facing.gd    turns 3D words round so you never read them backwards
  rack.gd            sets up the 28 pins
  scoring.gd         the scoring rules, on their own
  piece_catalog.gd   the list of draftable pieces (add new ones here)
  piece_guide.gd     the PIECE GUIDE page's groups and a playing tip for every piece
  draft_build.gd     draft and build rules
  cosmetics.gd       every marble look and its rarity
  hats.gd            builds the hat shapes
  eyes.gd            builds the eyes, and makes them blink and wince
  bot.gd             computer players (draft, build, roll, hub)
  net.gd             online play: hosting, joining, the lobby and what's sent
  loot_crates.gd     loot crate prices and odds
  closet.gd          the full-screen closet
  crate_screen.gd    opening a loot crate
  item_icons.gd      the little pictures of each look (and the trophy)
  profiles.gd        each seat's coins, owned looks, equipped look, career stats, name and recent matches (saved)
  marble_trail.gd    marble trails (ribbon, sparkles, flame and so on)
  track_gen.gd       makes random track layouts and applies track cards
  track.gd           builds the track's floor, walls and posts from the curve
  course_builder.gd  the build area, placed pieces, and the bomb
  chaos_crate.gd     CHAOS CRATE: the surprise piece that falls from the sky
  golden_pin.gd      GOLDEN PIN: which pin is gold each frame, and its paint
  crown_bounty.gd    CROWN BOUNTY: who wears the leader's crown, and who took them out
  teleporter.gd      the two-part teleporter pad
  wind_fan.gd        the wind fan piece
  steam_config.gd    the Steam App ID (480 for testing; change it to yours)
  steam_service.gd   everything that talks to Steam: lobbies, invites, presence, achievements
  achievements.gd    the achievement list, unlocking and saving
  achievement_icon.gd  draws the achievement badges
  hub.gd             the hub (practice run, closet plate, trophies, PLAY arch, name tags)
  ball_return.gd     the bowling end: lane, gutters, pit and ball return
  strike_replay.gd   records each roll and plays a strike back in slow motion
  match_awards.gd    the end-of-match awards (STRIKE KING, SPEED DEMON...)
  arena/             the five match worlds, one file each, plus shared helpers
  casino/            the casino island and blackjack
  sports_island.gd   the sports island: soccer pitch and scoreboard, trampoline and hoop
  jungle.gd          the hub's jungle: cliff walls, ruins, mushrooms, cave, waterfall, secret gems, critters
  low_poly.gd        shared helpers for building simple shapes, labels and confetti in code
  piece_style.gd     the painted-toy colours and patterns for every lane piece
  horse_race.gd      the Ball Derby betting minigame
  main_menu.gd       title screen, Play/Settings/Controls/Credits pages, pause menu
  photo_mode.gd      PHOTO MODE: a free camera over the paused game that saves screenshots
  daily_challenge.gd DAILY CHALLENGE: the day's track and pieces from the date, best scores and streaks
  ui_feel.gd         the pickaxe-on-rock feel: chipped stone look, chips, shine, screen jolt
  ui_sfx.gd          UI sounds (clink, shine...): code-made placeholders, swappable
  game_settings.gd   saved settings (screen, sound, camera, match options)
  decor.gd           start/finish arches, lanterns, braces, rocks, islands, buoys
  thumbnails.gd      live pictures of each piece for the draft cards
  booster_pad.gd, carpet_strip.gd, gutter_cut.gd, spinner.gd, tilt_table.gd   piece behaviour
  trapdoor.gd        the Trapdoor: doors that drop open on the roll clock
  boxing_glove.gd    the Boxing Glove: a spring glove that punches on the roll clock
  ice_patch.gd       the Ice Patch: no steering while a marble is on it
  cannon.gd          the Cannon: swallows a marble, then fires it where it points
  controls.gd        all the key and controller bindings
  controls_diagram.gd  the drawn keyboard and controller on the Controls page
  art_style.gd       the shared look: sky, haze and puffy clouds
  cloud_layer.gd     drifting clouds (match and hub)
  camera_rig.gd      follow camera
  hud.gd             everything on screen: scores, draft cards, ready screen, STRIKE!, scoreboard
  points_bars.gd     the coloured points breakdown bars under the scoreboard
fonts/               the two fonts and their licences
addons/godotsteam/   the GodotSteam plugin, once you install it (see docs/STEAM.md)
steam/achievements/  achievement icons to upload to Steam
tools/               make_achievement_icons.gd (redraws those icons)
ui/theme.tres        default font and text size for all menus
shaders/
  marble.gdshader    marble patterns (stripes, swirl, galaxy, lava...)
  water.gdshader     the moving water
  toy_paint.gdshader the painted-toy finish on the lane pieces
  bowling_lane.gdshader  the maple boards, dots, foul line and arrows on the track
tests/
  test_scoring.gd    checks the scoring rules
  test_controls.gd   presses fake keys and controller buttons through menus, settings and a match
  sim_roll.gd        plays frames with no one at the keys and prints results
  sim_items.gd       tries the teleporter, wind fan, Wall Breaker, Narrow Bridge and S-Bend, and
                     any newer piece by id (pop_bumper, pendulum, magnet, bounce_pad, boxing_glove, ice_patch, cannon, track_oil...)
  sim_skee.gd        rolls SKEE-JUMP at several speeds and prints the scores
  test_skee_jump.gd  a perfect 300 (coins, saved best, achievement), the HIGH SCORES board, SHORT! vs OVER!
  shot_pieces.gd     screenshots of the newest pieces, draft cards and SKEE-JUMP
  test_track_cards.gd  drops every TA card on a track and checks its preview and what it changed
  shot_ta.gd         screenshot of a TA card being placed (see the top of the file)
  shot_corkscrew.gd  screenshot of a Corkscrew from the side, passing under itself
  test_corkscrew.gd  drops a Corkscrew, checks the bridge height and posts, and rolls marbles round it
  test_strike_replay.gd  a strike plays the replay (after a track card too), any key skips it, everything ends up back in place
  fixed_track.gd     the same plain track every time, for tests that put a piece at a fixed spot (not a test)
  test_photo_mode.gd     the pause menu opens photo mode, the camera flies, zooms and tilts, Esc puts it all back
  shot_photo.gd          takes a photo-mode picture mid-roll (needs a real window) and checks the photo saves
  test_match_awards.gd   the award rules, and the awards screen before the podium (skippable)
  shot_replay.gd     screenshot part way through a strike replay (not a test)
  sim_gap.gd         rolls over a gap, with or without well-timed hops
  sim_hub.gd         checks the hub's teleports, closet, a loot crate, derby bet and PLAY arch
  test_crates.gd     opens 100,000 crates and checks the odds (1% trophy and so on)
  test_bot_dodge.gd  checks bots steer round pieces and get themselves unstuck
  sim_bots.gd        one idle person and three bots: checks bots draft, build and roll on their own
  test_achievements.gd  achievements unlock, count, save and reach Steam; the game runs fine with no Steam
  test_ring_loop_achievements.gd  LOOP THE LOOP, ACE PILOT and GHOSTBUSTER unlock (and bots don't get them)
  test_career_stats.gd  career stats add up each frame and match, save, and show on the CAREER STATS page
  test_recent_matches.gd  finished matches go on RECENT MATCHES in finishing order, save, keep the last 10, and show with the winner in gold
  test_player_names.gd  player names are tidied, picked on the closet's NAME tab, saved, and shown instead of P1 (not for bots), and online names that clash
  fake_steam.gd      a stand-in for Steam so tests can play over a "Steam lobby" without Steam
  sim_sports.gd      checks people-only island, name tags, a trampoline basket and a soccer goal
  sim_jungle.gd      checks the jungle: mushroom bounces, the hollow log, the cliff climb, secret gems and coins
  hub_view.gd        takes screenshots of the hub from any camera spot (not a test)
  find_clipping.gd   lists scenery poking into other scenery (or into the lane), worst first (not a test)
  net_host.gd, net_client.gd, run_net_test.sh   plays an online match between two copies of the game (`replay` also checks guests watch the strike replay; `island` checks a guest flies the biplane, sees the ghost and gets on the run board)
```

`main.gd` makes every decision (physics, who arrived first, who gets each pin). Each seat is a person at this computer, a bot, or (online) someone on another computer, and their input only reaches the game through `seat_lean()` and `seat_pressed()`. Online, the host runs `main.gd` as usual and fills those in from the network; the other computers copy what the host sends.

### Running the tests (optional)

From the project folder in a terminal, with `godot` being the path to your Godot program:

```
godot --headless --script res://tests/test_scoring.gd
godot --headless --script res://tests/test_crates.gd
godot --headless --fixed-fps 120 --script res://tests/sim_roll.gd
godot --headless --fixed-fps 120 --script res://tests/sim_gap.gd -- hop
godot --headless --fixed-fps 120 --script res://tests/sim_bots.gd
godot --headless --fixed-fps 120 --script res://tests/test_bot_dodge.gd
godot --headless --fixed-fps 120 --script res://tests/sim_sports.gd
godot --headless --fixed-fps 120 --script res://tests/sim_jungle.gd
godot --headless --fixed-fps 120 --script res://tests/sim_plane.gd
godot --headless --fixed-fps 120 --script res://tests/sim_solid.gd
godot --headless --script res://tests/test_achievements.gd
godot --headless --fixed-fps 120 --script res://tests/test_ring_loop_achievements.gd
godot --headless --script res://tests/test_how_to_play.gd
godot --headless --script res://tests/test_track_cards.gd
godot --headless --fixed-fps 120 --script res://tests/test_strike_replay.gd
godot --headless --fixed-fps 120 --script res://tests/test_match_awards.gd
godot --headless --script res://tests/test_controls.gd
godot --headless --fixed-fps 120 --script res://tests/sim_hub.gd
godot --headless --fixed-fps 120 --script res://tests/sim_items.gd
godot --headless --fixed-fps 120 --script res://tests/test_placement.gd
godot --headless --script res://tests/test_wild_frames.gd
godot --headless --fixed-fps 120 --script res://tests/sim_wild.gd
godot --headless --script res://tests/test_player_symbols.gd
godot --headless --fixed-fps 120 --script res://tests/sim_time_trial.gd
godot --headless --fixed-fps 120 --script res://tests/test_ui_feel.gd
godot --headless --script res://tests/test_photo_mode.gd
godot --headless --fixed-fps 120 --script res://tests/test_daily_challenge.gd
godot --headless --fixed-fps 120 --script res://tests/test_traps.gd
godot --headless --fixed-fps 120 --script res://tests/test_points_bars.gd
godot --headless --fixed-fps 120 --script res://tests/test_last_picks_first.gd
godot --headless --fixed-fps 120 --script res://tests/test_haunt.gd
godot --headless --fixed-fps 120 --script res://tests/test_too_easy.gd
godot --headless --fixed-fps 120 --script res://tests/test_chaos_crate.gd
godot --headless --fixed-fps 120 --script res://tests/test_skee_jump.gd
godot --headless --fixed-fps 120 --script res://tests/perf_probe.gd
godot --headless --fixed-fps 120 --script res://tests/test_corkscrew.gd
godot --headless --fixed-fps 120 --script res://tests/test_reactions.gd
godot --headless --fixed-fps 120 --script res://tests/test_trapdoor.gd
godot --headless --fixed-fps 120 --script res://tests/test_boxing_glove.gd
godot --headless --fixed-fps 120 --script res://tests/test_ice_patch.gd
godot --headless --fixed-fps 120 --script res://tests/test_cannon.gd
godot --headless --fixed-fps 120 --script res://tests/test_career_stats.gd
godot --headless --fixed-fps 120 --script res://tests/test_player_names.gd
godot --headless --script res://tests/test_piece_guide.gd
godot --headless --fixed-fps 120 --script res://tests/test_piece_picker.gd
godot --headless --fixed-fps 120 --script res://tests/test_recent_matches.gd
godot --headless --fixed-fps 120 --script res://tests/test_golden_pin.gd
godot --headless --fixed-fps 120 --script res://tests/test_big_finish.gd
godot --headless --fixed-fps 120 --script res://tests/test_crown_bounty.gd
godot --headless --fixed-fps 120 --script res://tests/test_builds_together.gd
GODOT=godot tests/run_net_test.sh
GODOT=godot tests/run_net_test.sh steam
GODOT=godot tests/run_net_test.sh replay
GODOT=godot tests/run_net_test.sh island
```

To hunt for clipping (things poking through each other), run the clipping finder on the hub or on a match world (0 beach, 1 city, 2 caves, 3 snow, 4 clouds) with a track seed. The `-d` matters: it lets the finder see which bit of code built each shape.

```
godot --headless -d --script res://tests/find_clipping.gd -- hub
godot --headless -d --script res://tests/find_clipping.gd -- world 3 1
```

Add `ghosts` on the end (`-- hub x x ghosts`) to check the physics instead: it lists things you can see but roll straight through, and solid shapes with nothing drawn there.

To check that no on-screen text overlaps other text (or runs off the screen), run the text checker with a real window. It steps through the title, settings, draft, a wild frame, build, roll, results, scoreboard and hub, lists any problems, and saves a picture of each screen into the folder you give it. The numbers are how many people and bots play:

```
godot --resolution 1280x720 --script res://tests/find_ui_overlap.gd -- shots/ 2 2
```

Add `names` on the end to give every player the widest possible name (WWWWWW) for the run, or `names=KYLE` for your own, to check player names fit on every screen.

`tests/perf_probe.gd` prints how long each frame takes during a match and in the hub.

The clipping finder prints pairs like `jungle.gd:_walls <-> hub.gd:_lookout` with how deep they overlap and where. Some are on purpose (the waterfall and the cave are built into the cliff), so look at the worst ones in the game before changing anything.
