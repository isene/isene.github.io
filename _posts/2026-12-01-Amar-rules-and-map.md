---
layout: post
comments: true
title: "Amar: new rules and a map"
image: /assets/posts/amar-cover.jpg
tags: [Technology, AI, Amar RPG]
thread: Amar
---

![Four adventurers charge out of a forest, swords and spears raised](/assets/posts/amar-cover.jpg)

Amar RPG started back in 1983 when I decided to make something better than RuneQuest. Mega RPG was published in 1987. Fast forward to now.

Yesterday the [Amar RPG](https://d6gaming.org/) got a full makeover. Then the Amar terminal app got a map of the kingdom with some neat functionality.

## The rules

- **Magick runs on cooldowns.** A spell costs nothing to cast. But it has a cooldown period before you can cast it again, depending on how hard it is. Every spell, ritual and potion is rewritten for this.
- **Three numbers, one rule.** Body Points, Damage Bonus and Magick Defense come from your skill totals. Divide, then round up. Every creature got new numbers to match.
- **Combat got tighter.** One weapon and armor table, the same in Combat and Equipment. Beat the defence by 5 and you do 1 more damage. Beasts bite, claw and gore. Poison has its own section.
- **Characters got more choice.** A dozen pairs of advantages and disadvantages, and the race modifiers in one table.
- **Lots of small stuff.** Soldier pay, odd prices, how much a mule carries, dead links, typos. Lots.

And [Amar rules 101](https://d6gaming.org/Amar_rules_101.html) is new. It teaches the whole game in ten minutes, with one young guard, one goblin and one fight.

## The map

[amar](https://github.com/isene/amar) is my companion at the game table. It runs in the terminal and keeps the campaign: the adventures, the party, the fights, the diary.

It got the rules updated. Then it got *tab 6*.

![The kingdom of Amar in the terminal, a marker on every town and a red line from Amaron to Borgheim](/assets/posts/amar-map.jpg)

- **Every place is on it.** A round marker for each town and village, coloured for each district.
- **The adventures too.** A square marker sits where each adventure plays out. `Enter` takes me straight to it.
- **The party leaves a line.** The red line is where the player characters have travelled. Older trips fade.
- **It follows the roads.** I never told amar where the roads are (the map is an Inkarnate picture from a few years ago). amar reads the picture: light grey is road, blue is water. So the party walks round the lake.
- **It goes back in time.** `,` and `.` step a day, `<` and `>` a month, `[` and `]` a year. The map shows where the party was then.
- **It zooms.** `+` and `-`, and `hjkl` to move around.

`y` copies the spot under the cursor. I paste it to Claude and say "put the keep adventure here". Done.

No timers. The map is drawn when I press a key, and never else. No drain on the battery :)

---

Link to this post: https://isene.org/2026/12/Amar-rules-and-map.html
