---
layout: post
comments: true
title: "SlopOS → Simple OS"
image: /assets/posts/sos-ships.png
tags: [Geekery, Technology]
thread: CHasm and assembly
---

![The Titanic, with water spilling over its short walls, beside an aircraft carrier where one sealed room is flooded](/assets/posts/sos-ships.png)

Read the first letters of my [Simple Lego Open Project OS](/2026/12/Lego-OS.html) again. S-L-O-P.

People keep telling me AI can only create slop. So I named the OS that Claude and I write together [SlopOS](https://github.com/isene/slopos). It has more than 200 committed versions so far.

The name will change. I made a product sheet for the OS I am aiming at, and called it Simple OS (sOS for short). When SlopOS matches that sheet, it gets the new name. That is also when it becomes my daily driver. It is already very close.

## The goal: a carrier-grade OS

The Titanic had walls between its rooms, but the walls stopped short of the top. Water spilled over, room after room, and the ship went down.

An aircraft carrier is a grid of sealed rooms. A hole floods one room, and she sails on.

Most operating systems are built like the Titanic. A bug in one driver can take the whole machine down.

Simple OS is the carrier. A bug or an attack stays inside one small brick. That is a carrier-grade OS.

It is not there yet. A bug already stays in its brick. The walls that stop an attack are built, and a test brick fails all seven attacks I throw at it. We'll get the whole fortification done in a few days.

## Swap bricks while it runs

![Toy bricks on a core that passes messages. The wifi brick is taken out, rewritten and plugged back in](/assets/posts/sos-bricks.png)

Every part is a small brick: the screen, the keyboard, the files, the sound, the network. The core is one small loop that passes messages between them.

A bug in the wifi? Take the brick out, rewrite it, plug it back in. The rest keeps running.

This part works today. I swap bricks on my laptop while I work. Even the core itself. No need to reboot for that.

## Files with tags, not folders

![Four files with tags, shown flat, as a folder tree, by person and by month. Moving a file in a folder tree can mean copying every byte; retagging changes one word](/assets/posts/sos-tags.png)

All files lie flat on the disk, each with tags. A folder tree is just one view of the tags, and I can have as many views as I like.

A file can show up in three places, with no copies. No symlinks, no hard links, no shortcuts.

Moving a file in a typical file system folder tree can mean copying every byte of it. In TFS, the Tagged File System, I change one tag... one word.

My file manager [pointer](https://github.com/isene/pointer) will still open in the file tree as the default view. From there I widen it to any other view: by person, by month, by project.

The idea is old. BeOS and Microsoft's WinFS had it ([more about this in the last post](/2026/12/Lego-OS-Update.html)). People had to tag every file by hand, and nobody can be bothered. Rules handle most tags, and Claude tags the rest as a file is saved. I *could* add my manual tags, but I don't have to.

## The new name

TFS is the last big piece. When it is in place, SlopOS becomes Simple OS, and I leave Linux.

Stay tuned...

---

Link to this post: https://isene.org/2026/12/SlopOS-SimpleOS.html
