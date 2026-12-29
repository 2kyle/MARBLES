# MARBLES 4P Backlog

This is the to-do list for the game, **most important at the top**. Every night at 2 AM (New York time), Claude takes the top item marked **To do**, builds it on its own branch, and opens a pull request for you to playtest. Once its tests pass it's merged into `main`, and you can ask for tweaks or a revert any time.

**How to use this list**

- **Add an idea:** just tell Claude in the project chat ("add an idea: a loop-de-loop piece"). You can also type it here yourself.
- **Change the order:** move items up or down. The top **To do** item is built next.
- **Remove an idea:** delete it, or tell Claude.
- Items marked *(suggested by Claude)* are Claude's guesses at good next steps. Reorder or delete them freely.

**What the labels mean**

- **To do**: waiting to be built.
- **In review**: built, with a pull request waiting for your playtest. The branch name is next to it.
- **Done**: you approved it and it's in `main`.
- **Dropped**: you said no, so it was left out.

## Up next

*(Nothing left. Tell Claude a new idea, or it picks a small one itself.)*

## Needs you (Claude can't do these alone)

- **Pick the game's real name:** the title is **BOWLING WIP** as a stand-in. Tell Claude the name you want and it changes everywhere at once (`TITLE` in `scripts/main_menu.gd`). Moved here on November 28 because only you can choose it.
- **Steam setup:** install the GodotSteam plugin, try online play with a friend, then get your own Steam App ID. Step-by-step guide: [docs/STEAM.md](docs/STEAM.md).
- **Your first Blender model:** make a bowling pin in Blender and export it to `assets/models/pin/pin.glb`. Beginner guide: [docs/BLENDER.md](docs/BLENDER.md). Once it works, tell Claude what you'd like to model next (marble, hats, track pieces, hub trees and rocks) and it'll hook that up the same way.
- **Sound and music:** you're adding these yourself, so Claude leaves audio out.
- **Textures:** the game has empty texture slots waiting for hand-made pictures (lane wood, pieces, scenery, marbles, hub grass). Drop a file with the right name in `assets/textures/` and it shows up. What to make and where to find free ones: [assets/textures/README.md](assets/textures/README.md).

## In review

**Easiest way to playtest:** the branch `nightly/all-in-one` has all five of these in one game (December 29).

- **In review** · **Bug fix night: strike replay and Loop-de-Loop** *(suggested by Claude)* (December 26, branch `nightly/strike-replay-fix`)
  Strike replays show the pins getting hit again after someone places a track card (they were already lying down). The Loop-de-Loop's booster is stronger, so marbles no longer drop off the top when it's in a left bend. The tests that failed at random now use the same track every time.
- **In review** · **Cannon piece** *(suggested by Claude)* (December 24, branch `nightly/cannon-piece`)
  A new piece: roll into the little circus cannon and it swallows your marble (GULP!), fizzes for a moment, then fires you high through the air the way it points (BOOM!). Aim it down the lane for a flying shortcut, or sideways to shoot rivals over the wall for the TRAPPED! point. One marble at a time, one shot each per frame. Works online.
- **In review** · **Crown Bounty** *(suggested by Claude)* (December 25, branch `nightly/crown-bounty`)
  From frame 2, whoever is in the lead rolls with a gold crown over their marble. If your piece traps or knocks them out you get 2 extra points and a CROWN DOWN! pops up. Nobody wears it while the lead is tied. Settings > CROWN BOUNTY switches it off; online, the host's setting decides. Not used in the daily challenge.
- **In review** · **Smarter bots** *(suggested by Claude)* (December 27, branch `nightly/smarter-bots`)
  Bots steer round pieces they spot, and better bots spot more of them. A bot stuck behind a piece backs up and goes round it (hopping if it needs to), instead of sitting there for 6 seconds until the game rescues it. They still miss some, so traps still work.
- **In review** · **Haunt your pieces** *(suggested by Claude)* (December 28, branch `nightly/haunt-your-pieces`)
  Once your marble is out, press your hop key once and a ghost pops out of every piece you've placed with a BOO!, shoving rival marbles close by. Knock one off for the TRAPPED! point. Settings > HAUNT switches it off; online, the host's setting decides. Not used in the daily challenge.

## Done

- **Done** · **Big Finish** *(suggested by Claude)* (December 23, merged in #34, branch `nightly/big-finish`)
  In the last frame of a match every point counts double, so nobody is out of it until the end. A splash opens the last draft, the badge says POINTS x2, and the points bars get a DOUBLE chunk. Settings > BIG FINISH switches it off; online, the host's setting decides. Not used in the daily challenge.

- **Done** · **Golden Pin** *(suggested by Claude)* (December 22, merged in #33, branch `nightly/golden-pin`)
  Every frame one pin in the rack is gold, with a +3 floating over it. Knock it down for 3 extra points. It's a different pin each frame, never the front one. Settings > GOLDEN PIN switches it off; online, the host's setting decides.

- **Done** · **Recent matches** *(suggested by Claude)* (December 21, merged in #32, branch `nightly/recent-matches`)
  ACHIEVEMENTS > CAREER STATS > RECENT MATCHES lists the last 10 matches finished on this computer: when, how many frames, daily or online, and everyone from first to last in their colour with their score. The winner's score is gold.

- **Done** · **Choose the pieces** *(suggested by Claude)* (December 20, merged in #31, branch `nightly/piece-picker`)
  PLAY > PIECES: an ON/OFF switch for every piece, item and track card. Switched-off ones never turn up in the draft or a chaos crate. ALL ON puts everything back. Online, the host's choice counts; the daily challenge always uses everything.

- **Done** · **Player names online** *(suggested by Claude)* (December 19, merged in #30, branch `nightly/player-names-online`)
  Each player's closet name now goes round the online lobby, so the scoreboard, draft, flags, name tags and boards show real names online too instead of P1 to P4. Renaming on the island updates everyone. If two friends pick the same name, the second shows as P2 (or their seat) during the match.

- **Done** · **Player names** *(suggested by Claude)* (December 18, merged in #29, branch `nightly/player-names`)
  A NAME tab in the closet: pick a name of up to 6 letters, arcade-style (up/down changes a letter, left/right moves). It shows instead of P1 on the scoreboard, draft, flags, name tags, trophies and boards. Bots keep BOT names; online games still say P1 to P4.

- **Done** · **Piece guide** *(suggested by Claude)* (December 17, merged in #28, branch `nightly/piece-guide`)
  HOW TO PLAY > PIECE GUIDE lists every piece, track card and item with its picture, what it does and a playing tip, so friends trying the game can read up before a match. Pieces from the latest update say NEW!.

- **Done** · **Career stats page** *(suggested by Claude)* (December 16, merged in #27, branch `nightly/career-stats-page`)
  ACHIEVEMENTS > CAREER STATS shows each player's lifetime totals side by side: matches, wins, frames, pins, strikes, knockouts, traps, falls and best match score, with the leader of each row in gold. Bots don't count; online games count for P1.

- **Done** · **Ice Patch piece** *(suggested by Claude)* (December 15, merged in #26, branch `nightly/ice-patch-piece`)
  A new piece: a slippery sheet of ice. While a marble is on it, steering does nothing, so it slides on the way it was going (with a SLIP!). Line up early or hop across. Works the same online.

- **Done** · **Boxing Glove piece** *(suggested by Claude)* (December 14, merged in #25, branch `nightly/boxing-glove-piece`)
  A new piece: a red boxing glove on a spring at the side of a striped strip. Every 2.8 seconds it winds up (amber lamp) and punches marbles sideways with a POW!. Turn it to aim the punch. Knock a rival off the track for the TRAPPED! point. Bots hop it, and it punches at the same moment for everyone online.

- **Done** · **Trapdoor piece** *(suggested by Claude)* (December 13, branch `nightly/trapdoor-piece`)
  A new piece: two wooden doors in the lane that drop open every 3.2 seconds (amber lamps blink first, red while open). Fall in and you're out; whoever placed it gets +2. Hop it or time your run. Bots hop it, and it opens at the same moment for everyone online.

- **Done** · **Quick reactions** *(suggested by Claude)* (December 12, branch `nightly/quick-reactions`)
  Press your react key (P1 F, P2 /, P3 P, P4 Num +) or flick the right stick during the draft, build or roll to pop a picture bubble over you: laughing, angry, thumbs up or wow. No sound, just pictures, and it works online too.

- **Done** · **TOO EASY! rule** *(suggested by Claude)* (December 11, branch `nightly/too-easy-rule`)
  A Settings switch (on to start with): if every marble reaches the pins and every pin falls, nobody gets the +5 sweep bonus that frame and a big red TOO EASY! stamp shows.

- **Done** · **Points breakdown bars** *(suggested by Claude)* (December 11, branch `nightly/points-breakdown-bars`)
  Under the scoreboard after each frame, each player's bar grows in coloured chunks (PINS, SWEEP, RACE, KO, TRAP) with a label on each, so you can see why everyone scored. Works online too.

- **Done** · **Chaos crate** *(suggested by Claude)* (December 11, branch `nightly/chaos-crate`)
  Now and then (about 1 frame in 4, never frame 1) a crate falls onto the track after the build and leaves a surprise piece nobody picked, with a warning sign and a grey flag; it never scores anyone points. Settings > CHAOS CRATE switches it off.

- **Done** · **Ring and loop achievements** *(suggested by Claude)* (December 3, merged December 11, branch `nightly/ring-loop-achievements`)
  New achievements: LOOP THE LOOP (go round a Loop-de-Loop), ACE PILOT (a SKY RINGS lap under 20 seconds) and GHOSTBUSTER (beat the ghost by a second). Online, the host tells a guest's computer when the guest earns one.

- **Done** · **Corkscrew TA** *(suggested by Claude)* (December 2, merged December 11, branch `nightly/corkscrew-track`)
  A new track card: a full spiral that drops about 6 m and comes out underneath itself. Track cards may cross over the track when they're at least 5 m above it, and support posts never poke through the track below.

- **Done** · **SKEE-JUMP extras** *(suggested by Claude)* (December 1, merged December 11, branch `nightly/skee-jump-extras`)
  A PERFECT 300 achievement, SKEE-JUMP for online guests, and a HIGH SCORES board beside the lane with each player's best game.

- **Done** · **Online biplane, ghost and run board** *(suggested by Claude)* (November 30, branch `nightly/online-island-extras`)
  Online guests now see the biplane (and can fly it, with SKY RINGS coins paid on their own computer), the TIME TRIAL clocks and the ghost, and everyone's best run goes up on the RUN RECORDS board.

- **Done** · **Last two WILD FRAMES rules** *(suggested by Claude)* (November 29, branch `nightly/giant-pins-and-fog`)
  GIANT PINS (a rack of 10 huge pins, 3 points each) and FOG (thick fog while the marbles roll, so you only see the lane near you). That completes the new wild frame rules.

- **Done** · **Strike replay online** *(suggested by Claude)* (November 28, branch `nightly/strike-replay-online`)
  The slow-motion strike replay now plays in online games too, and everyone watches it together: the host plays it and sends the marbles and pins to the guests. Only the host can skip it.

- **Done** · **Last place picks first** *(suggested by Claude)* (November 27, branch `nightly/last-place-picks-first`)
  Whoever is last on the scoreboard gets a FIRST PICK badge and a 2.5 second head start in the draft (ties share it), so matches stay close and chaotic to the end. Settings > LAST PICKS FIRST switches it off.

- **Done** · **TRAPPED! points** *(suggested by Claude)* (November 26, branch `nightly/trapped-points`)
  When a rival's marble touches your piece and falls off the track within 3 seconds, "TRAPPED BY P2!" pops up in your colour and you get +1 point (and so +1 coin). A TRAPPER match award for the most traps.

- **Done** · **Owner flags** *(suggested by Claude)* (November 25)
  Every placed piece has a little pennant in the colour of the player who put it there, so you can see whose trap got you.

- **Done** · **More screens checked for overlapping text** (November 25)
  `tests/find_ui_overlap.gd` now also checks the PLAY, DAILY CHALLENGE, HOW TO PLAY, ONLINE, CONTROLS, ACHIEVEMENTS and CREDITS pages, the pause menu, photo mode, the closet and the loot crates.

- **Done** · **Daily challenge track** *(suggested by Claude)* (November 25, branch `nightly/daily-challenge-track`)
  DAILY CHALLENGE on the title screen: one track a day, the same for everyone (the date picks the track, world, three starting pieces and the crates). 5 frames, no bots, best score today and a day streak per player.

- **Done** · **Photo mode** *(suggested by Claude)* (November 24, branch `nightly/photo-mode`)
  Pause, pick PHOTO MODE, and fly a free camera round the frozen game (move, up/down, look, zoom, tilt, hide the help) and save a PNG screenshot with Enter / P or A. Photos go in the game's `screenshots` folder (O opens it). Not in online games.

- **Done** · **Pickaxe-on-rock UI feel** (November 23)
  Chipped, faceted stone look for every button, panel and card; clink and shine sounds (placeholders you can swap, see docs/UI_FEEL.md); rock chips, squash and a screen jolt on every press; Settings > UI SHAKE.

- **Done** · **Massive content update** (November 23)
  **Loop-de-Loop** piece (a full vertical loop with a booster and a funnel), the **Bounce Pad is now aimed** (turn it to fling marbles sideways), four new **WILD FRAMES** rules (TINY BALLS, REVERSE STEER, MAGNET MANIA, WINDY), a **TIME TRIAL ghost** that races your best run, **SKY RINGS** for the biplane (a timed lap through eight rings, 20 coins), a **neon LANES sign** and **SHOE RENTAL** counter by the PLAY arch, and a pop word for each world when a marble falls off (SPLASH!, KER-SPLAT!, FIZZLE!, FLUMP!, POOF!).

- **Done** · **Colour-blind friendly marbles** *(suggested by Claude)* (November 23)
  A **PLAYER SYMBOLS** setting: each player gets a shape as well as a colour (P1 circle, P2 triangle, P3 square, P4 cross), floating over their marble and next to their name on the score chips, scoreboard, draft pointers, coins screen, awards and island name tags.

- **Done** · **Polish pass** (November 23)
  WILD FRAME badges (on the tag, the splash, the scoreboard, plus a screen glow and a "next up" teaser), no overlapping text at 720p or 1080p (checked by `tests/find_ui_overlap.gd`), smoother hub (about a quarter of the triangles, draft card pictures only drawn when shown), GRAPHICS also sets edge smoothing and shadows and steps down by itself on slow computers, best time on the time trial clock, tidier pop words, and leaner code.

- **Done** · **Biggest update yet** (November 22)
  Pieces no longer clip into walls or each other (each piece's real outline is checked, and the build cursor shows it). Smoother placing: the cursor speeds up as you hold, moves the way the camera faces, snaps to the nearest free spot, and says why a spot is blocked ("HITS THE WALL"). Tidier screens: draft cards and the key hints always fit, and long menus scroll. Eyes now sit in the ball's finger holes, with the thumb hole as a mouth. Solid hub rocks, stones, garden and cones. More depth: ink outlines, soft shadows in corners, a **GRAPHICS** setting (Low / Medium / High) and texture slots for hand-made art. New: **WILD FRAMES** (every third frame bends a rule, with a Settings switch), a hub **TIME TRIAL** with a RUN RECORDS board, controller **RUMBLE** (with a Settings switch), more pop words (WHOOSH!, ZAP!, GUTTER!, BONK!, WHACK!) and pin statues by the PLAY arch.

- **Done** · **Big Saturday update**
  4 new pieces (Pop Bumper, Pendulum, Magnet, Bounce Pad), 3 new TAs (Oil Slick, Zig-Zag, Rollercoaster Hill), the retro alley look (LOUNGE / ARCADE filter, marquee chase lights, warmer light), forgiving hops with squash and stretch and an air shadow, a retro sign title and livelier menus and draft cards, comic pop words, and the SKEE-JUMP minigame.

- **Done** · **Match awards** *(suggested by Claude)*
  At the end of a match, before the podium, a MATCH AWARDS screen: STRIKE KING (most strikes), PIN CRUSHER (most pins in one roll), SPEED DEMON (fastest marble to the pins) and DEMOLITION (most pieces blown up with bombs). Skippable with any key.

- **Done** · **Strike replay** *(suggested by Claude)*
  After a strike, the roll plays again in slow motion from a low camera by the pins, with cinema bars and a REPLAY tag, then carries on to the STRIKE! banner and the scoreboard. Press any key to skip. Can be switched off in Settings. Not in online games yet.

- **Done** · **Jungle hub island**
  The hub island becomes an explorable jungle: rock mountain walls all round, the casino and sports islands pulled in close and facing the island, temple ruins, a cliff climb, bouncy mushrooms, a hollow log, a crystal cave, a waterfall, six secret gems that pay coins, and parrots, frogs and a monkey.

- **Done** · **Smoother track-altering (TA) placing + 2 new TAs**
  TA previews are a see-through gold piece of track with arrows, a start line with flags, red for danger, a dotted line for where the rest of the track goes, and "WON'T FIT HERE" in red instead of vanishing. New TAs: **S-Bend** and **Narrow Bridge**.

- **Done** · **How to play** pop-up *(suggested by Claude)*
  A short, skippable picture guide (draft, build, roll) with keyboard and controller button prompts. Pops up before the first match, and lives on the title screen as HOW TO PLAY.
