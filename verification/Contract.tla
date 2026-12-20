---- MODULE Contract ----
\* sync: f4a118161ac69d4e23b2368ca889f7826a8393ba
EXTENDS Naturals
CONSTANT Cases
\* anchor sample: verification/model.k:5@f4a1181
\* anchor accepted: verification/model.k:5@f4a1181
\* anchor post: verification/model.k:5@f4a1181
VARIABLES sample, accepted, post
vars == <<sample, accepted, post>>
Expected == {15,25,35}
Observed == {15,25,35}
PostOK == {1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40}
Init == /\ sample = 0 /\ accepted = FALSE /\ post = TRUE
\* anchor Evaluate: verification/model.k:5@f4a1181
Evaluate == /\ sample = 0
            /\ \E i \in 1..Cases :
                /\ sample' = i
                /\ accepted' = (i \in Observed)
                /\ post' = (i \in PostOK)
\* anchor Done: model-only — terminal observation
Done == /\ sample > 0
        /\ UNCHANGED vars
Next == Evaluate \/ Done
ContractHolds == (sample = 0) \/ ((accepted = (sample \in Expected)) /\ post)
====
