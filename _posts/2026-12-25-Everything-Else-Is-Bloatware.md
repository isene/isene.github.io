---
layout: post
comments: true
title: "Everything Else Is Bloatware"
image: /assets/posts/everything-else-is-bloatware.png
tags: [Geekery, Technology]
thread: CHasm and assembly
---

![A mountain of grey boxes tagged features, settings, plugins, updates and telemetry, beside a small brick laptop that shows one person](/assets/posts/everything-else-is-bloatware.png)

Any program that caters to more users than just me is [bloatware](/2026/09/Bloatware.html).

Yeah, that sounds extreme. Let me explain. A program that serves us both must contain code that isn't for me, unless you have exactly my needs, hardware and habits. The software will contain features I never use, settings I never touch, contingencies for situations I will never be in. By that standard, all general-purpose software is bloated.

Until recently, that was simply the price of using a computer. Nobody could write a whole software stack for one person. Now I can, with [Claude Code](https://claude.com/claude-code).

## It started with a fan

I didn't set out to build an operating system. I wanted my laptop to be quiet. That meant draining as little battery as possible, so the [fan](/2026/05/Fan.html) would never need to start.

I began at 8 to 9 watts and only sometimes idling at between 5 and 6 watts. I [tuned Linux](/2026/09/The-Watt-Quest.html) for some nine months and [replaced the programs I use with my own](/2026/04/MyTools.html). Now I am down to almost 2.6 watts at idle.

Those programs became two suites: [CHasm](https://github.com/isene/chasm) and [Fe2O3](https://isene.org/fe2o3/). Each tool does what I need it to do, and nothing else.

## Then the OS itself

But Linux also caters to everyone. So the next step was obvious, if slightly mad: my own operating system. It began as [SlopOS](/2026/12/SlopOS-SimpleOS.html), a nod to the claim that AI only creates slop. It is now [Brix OS](/2026/12/Brix-OS.html).

My OS [idles below 2.6 watts](/2026/12/Brix-OS.html). Lower than my excessively tuned Linux. And the number keeps dropping, because I control the whole stack, from the hardware up.

## No packages

This changes how I think about software.

If I get a new laptop, I don't look for a system that supports it. Claude Code and I [write the drivers](/2026/12/SimpleOS-Graphics-Chip.html) for that exact hardware, and nothing more.

If my OS lacks something I need, I don't install a package. A package solves my problem plus a thousand problems I don't have. I make the one function that is missing, and move on.

The software grows only when I need something, and only by as much as I need.

## The trade

Brix OS is not for you. That is the whole point. It would be bloatware if it were.

It also means there is no community to fix my bugs and no vendor to call (though I never called a vendor for any such thing in my life). If something breaks, it is on Claude Code and me. I find that a fair price for a machine that does exactly what I want and nothing else.

People have written their own tools, and even their own operating systems, before. But one person having the full stack, from drivers to applications? Tailored to his own needs and one specific laptop, as his everyday way of making software? This may be the least bloated personal computing anyone has had.

For decades we have adapted ourselves to software made for everyone. It is now possible to turn that around.

What would your computer look like if it were made only for you?

The Djini is indeed out of the bottle.
