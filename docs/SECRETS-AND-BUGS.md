# Secrets and bugs

What the code does differently from what it seems, and what is in the ROM and never used. Each with its address; nearly all of them
are checked in the tests.

## The ball that skips on water

![The ball skips on the water](imagenes/bota.gif)

With the W1 and almost full power (116 out of 120 or more), if the ball lands in the water there is almost one chance in four
that it skips and carries on, like a flat stone (`bota_en_el_agua`, 0x5A2D). Only once per shot. This is hole 8; the random number was picked in RAM.

## Starting with SELECT

On the title screen SELECT also takes you to the menu (0x4174), and changes something the game never mentions: instead of
suggesting a club from the distance, it suggests for every shot the last one that player used, or the W1 at the start of a hole (0x696B). It lasts until the next game.

## Pac-Man, twice

The menu marker is a Pac-Man (0x4E76), and so is the third lake. That lake is only on hole 11.

## WINNER IS PLAYER 1, always

At the end of a game by strokes the game writes who won and goes back to the title without waiting (0x64AB): the message lasts
less than two frames. It does not check who it is either: the 1 is only changed to a 2 in match play. Nobody notices precisely because
there is no time to read it; the winner can be seen on the scorecard, which comes up before.

## A zero wind still pushes

The wind always turns the ball by at least one direction (0x5F6C), even at speed 0.0 or blowing straight behind. A straight
shot with an iron or a wood always bends; the PW and the putter do not.

## The SW goes farther than the PW

The SW is the bunker club, the highest of all, and still reaches 29 dots against the PW's 27 (0x5C25).

## The metres are not a measure

With the W1 at full power the ball covers the same distance on screen on every hole. But the metres of each hole were typed in
by hand, and the same shot is worth more metres on some than on others.

## An edge that does not stop

On the green, a ball that reaches the edge of the screen stops. Not on the left: the jump the other three have is missing (0x7072).

## Sums that are off by a little

- The division fails when the divisor is above 127: if the remainder overflows eight bits, it does not subtract (`divide`, 0x4693).
  The game divides by 255 to work out the steps of each shot (0x61CD), and in a quarter of the cases it comes out one too few.
- Directions go from 1 to 76. When the wind, a slope or the cup makes the count wrap round, 75 is added or subtracted instead of 76
  (0x5F82, 0x76E5), and the ball turns one direction too many. The rest of the game does it right.

## Leftovers

- A routine that lights a dot, twin of the one that clears them (`enciende_punto`, 0x4665): nobody calls it.
- Another that writes a byte in hexadecimal (`pinta_hexadecimal`, 0x4795), the kind used for debugging.
- One line too many after the title colours (0x48E2), a stray byte after the header (0x4010) and a 0xFC after the last hole (0x7C4D).
- Four variables that are written and never read (0xE060, 0xE061, 0xE078 and 0xE083).
- 12 bytes of 0xFF at the end (0x7FF4): that is all the room there was left.
