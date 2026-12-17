// Check whether the head crosses the lower edge while rising and whether the horizontal intervals overlap.

1.5 => float headBefore;
4.0 => float headAfter;
3.0 => float bottom;
2.0 => float left;
2.6 => float right;
<<< "block hit", headBefore <= bottom && headAfter >= bottom && right > 2.5 && left < 4 >>>;
