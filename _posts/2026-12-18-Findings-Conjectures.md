---
layout: post
comments: true
title: "findings and Claude Conjectures"
image: /assets/posts/findings-conjectures.jpg
tags: [AI, Science, Technology]
thread: Fe₂O₃
---

![A strand of DNA with one odd rung, and a star with a planet crossing it](/assets/posts/findings-conjectures.jpg)

This is a kind of mystery search in old data. Could prove to be fun. The search goes on...

Ten days ago I wrote about [findings](/2026/12/Findings.html), a search for new treasures in old public data. Yesterday Anthropic published [Claude Conjectures](https://www.anthropic.com/conjectures). Same idea, but specifically for biology... on a scale I can only dream of.

## What they did

Claude agents read public data on genes and proteins. That is about 600 billion letters of DNA from 530,000 genomes. Add 2.27 million protein structures. They worked in teams of up to 100. Claude read much of the raw DNA directly, with no tools. They call it "genome gazing".

The agents wrote down about 2.3 million leads. They had 4.9 million research papers to check each lead against. 17 scientists reviewed 690 of the best. 270 made the final list: the [conjectures](https://conjectures.claude.com/), open for anyone to test in a lab.

Four are already confirmed in the lab. One is a new family of enzymes. Another lead is a possible 23rd amino acid. That one still waits for its test.

## Two ways to trust a find

When an AI says "nobody has seen this before", why believe it?

Their answer is the lab, and scientists reading the best leads. Four confirmed finds say the method works.

*findings* has no lab. Its answer is a test it runs on itself. It hides the known planets, searches, and counts how many it finds again. It found 61 percent in three months of Kepler data, and 75 percent in four years. Every find must also be stronger than noise, measured on the same star's light turned upside down. And it must come back in a second look.

Their agents read the raw data. In *findings*, Claude never does. Claude writes the search code and judges the few finds left at the end.

## What I took from them

One check was missing in *findings*: is it already in a paper? The catalogues list the known planets. They don't list every odd dip someone once wrote about.

The Conjectures agents checked their leads against the papers, and the team tested that check. They gave the system 12 well-known finds in disguise. A judge who did not know which was which checked if it called them new.

Now *findings* does the same. For each find left, it gets the papers that name the star from [SIMBAD](https://simbad.cds.unistra.fr/simbad/), the big catalogue of the sky. Claude reads the list and answers "KNOWN", with the paper, or "NEW". The check is tested too: 10 known planets with their catalogue entry hidden, and 10 made-up dips on other planet stars.

The first run found the paper for all 10 known planets, and called all 10 made-up dips new. One answer even guessed that its dip was made up for a test. The known planets were the easy half: Claude also found them in Kepler's own planet table.

The one real candidate, the dip on the red giant, came back NEW. Four papers name the star. None of them reports the dip.

![The trust page in findings, with the new paper check at 10 of 10 and 10 of 10](/assets/posts/findings-papers.png)

## So far

They found four things the lab confirmed, and 270 more to test. *findings* has searched 1,000 stars and found nothing new yet.

On this project, for me, the journey is the destination. Moving on as long as it's fun.

---

Link to this post: https://isene.org/2026/12/Findings-Conjectures.html
