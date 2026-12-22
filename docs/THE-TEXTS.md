# The texts

Every text in the ROM, read with `tools/formatos.py` (`textos`). They are already in English; the third column says what each one means.
Those on the title and the menu are in ASCII; the ones used during play have their own numbering, with the alphabet repeated in white and
in red, which is why some messages come in two colours.

| Address | Original | What it means | Where |
|---|---|---|---|
| 0x488E | PRESENTS | PRESENTS | title |
| 0x4897 | (C) 1985 NAMCO LTD. | (C) 1985 NAMCO LTD. | title |
| 0x48A9 | ALL RIGHTS RESERVED | ALL RIGHTS RESERVED | title |
| 0x48BD | PUSH SPACE KEY | PUSH THE SPACE KEY | title |
| 0x40D7 | SELECT GAME MODE | SELECT GAME MODE | menu |
| 0x40E8 | ONE PLAYER | ONE PLAYER | menu |
| 0x40F4 | STROKE PLAY | STROKE PLAY (two players, fewest strokes) | menu |
| 0x4100 | MATCH PLAY | MATCH PLAY (two players, most holes) | menu |
| 0x5411 | NO. | NO. (the hole) | panel |
| 0x5434 | m | m (metres) | panel, after the distance |
| 0x5451 | PAR | PAR | panel |
| 0x5418 | SCORE | SCORE (strokes over par, or holes up) | panel |
| 0x5438 | SHOT | SHOT | panel |
| 0x5458 | CLUB | CLUB | panel |
| 0x611D | WAIT A MOMENT | WAIT A MOMENT | while the hole is drawn |
| 0x6809 | SELECT CLUB | SELECT CLUB | choosing the club |
| 0x6B63 | SELECT DIRECTION | SELECT DIRECTION | choosing the direction |
| 0x6CD7 | SELECT POWER | SELECT POWER | choosing the power |
| 0x665F | INTO BUNKER | INTO A BUNKER | where it landed |
| 0x666B | ON FAIRWAY | ON THE FAIRWAY | where it landed |
| 0x6676 | ON ROUGH | IN THE ROUGH | where it landed |
| 0x667F | UNDER TREE | UNDER A TREE | where it landed |
| 0x5EED | INTO WATERHAZARD | INTO THE WATER HAZARD | into the water |
| 0x5EFE | PENALTY +1 | ONE PENALTY STROKE | into the water |
| 0x5F0F | OB. PENALTY +1 | OUT OF BOUNDS, ONE PENALTY STROKE | out of bounds |
| 0x65BD | CHIP IN | CHIP IN | holed from off the green |
| 0x66C6 | HOLE IN ONE | HOLE IN ONE | holed in one stroke |
| 0x66D7 | CONGRATULATIONS | CONGRATULATIONS | holed in one stroke |
| 0x743F | NICE ALBATROSS | NICE ALBATROSS (three under par) | result of the hole |
| 0x7450 | NICE EAGLE | NICE EAGLE (two under par) | result of the hole |
| 0x7461 | NICE BIRDIE | NICE BIRDIE (one under par) | result of the hole |
| 0x7472 | NICE PAR | NICE PAR | result of the hole |
| 0x7483 | BOGEY | BOGEY (one over par) | result of the hole |
| 0x7494 | DOUBLE BOGEY | DOUBLE BOGEY (two over par) | result of the hole |
| 0x74A5 | TRIPLE BOGEY | TRIPLE BOGEY (three over par) | result of the hole |
| 0x74B6 | FIGHT | KEEP FIGHTING (four or more over par) | result of the hole |
| 0x74F7 | OVER TIMES | TOO MANY STROKES | too many strokes |
| 0x743A | EVEN | EVEN | score: level with par |
| 0x659B | THIS HOLE FOR 1P | THIS HOLE FOR 1P (or 2P) | match play |
| 0x65AC | THIS HOLE IS DRAW | THIS HOLE IS A DRAW | match play |
| 0x719D | HIS BALL IS OK ? | IS HIS BALL OK? (do you concede the putt?) | match play |
| 0x64C8 | WINNER IS PLAYER1 | THE WINNER IS PLAYER 1 (or 2) | end of a two-player game |
| 0x64D9 | ENTER PLAY OFF | THE PLAY-OFF BEGINS | tie in match play |
| 0x673D | GAME OVER | GAME OVER | end |
| 0x7F69 | OUT | OUT (the front nine) | scorecard |
| 0x7F6D | IN | IN (the back nine) | scorecard |
| 0x7F71 | TOTAL | TOTAL | scorecard |
| 0x7F77 | BEST SCORE | BEST SCORE | scorecard |
| 0x7C60 | HALF TIME | HALF TIME | scorecard, after hole 9 |
| 0x7C57 | GAME OVER | GAME OVER | scorecard, after hole 18 |
| 0x7C69 | PLAY OFF | PLAY OFF | scorecard, after hole 18, if tied |
| 0x7C72 | PUSH SPACE KEY | PUSH THE SPACE KEY | scorecard |
