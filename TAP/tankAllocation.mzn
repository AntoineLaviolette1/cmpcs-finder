include "at_least.mzn";

int: numCargos;
int: numTanks;

array[1..numTanks] of 0..1500: capacities;
array[1..numTanks] of set of int: neighbours;
array[1..numTanks] of set of int: impossibleCargos;
array[1..numCargos] of 0..7500: volumeToShip;
array[int] of set of int: incompatibilities;

int: FREE_TANKS;

array[1..numTanks] of var 0..numCargos: allocation;

% all volumes are shiped
constraint ::"Volumes" forall(c in 1..numCargos)(sum(t in 1..numTanks where allocation[t] = c)(capacities[t]) >= volumeToShip[c]);

% no tanks filled with impossible cargo
% constraint forall(t in 1..numTanks)(not (allocation[t] in impossibleCargos[t]));
constraint :: "hard" forall(t in 1..numTanks)(forall(ic in impossibleCargos[t]) (allocation[t] != ic));

% no neighbours incompatibilities
% constraint forall(t in 1..numTanks)(forall(n in neighbours[t])(not ({allocation[t], allocation[n]} in incompatibilities)));
% constraint forall(t in 1..numTanks)(forall(n in neighbours[t])(forall(i in incompatibilities)(allocation[t] != i[1] \/ allocation[n]  != i[2])));
constraint :: "hard" forall(t in 1..numTanks)(forall(n in neighbours[t])(forall(i in incompatibilities)(if allocation[t] == i[1] then allocation[n]  != i[2] endif)));


var 0..numTanks: freeTanks;
constraint :: "objective" freeTanks = count(allocation, 0);

% infeasibility constraint
constraint :: "hard infeasibility" freeTanks >= FREE_TANKS;

ann: search_ann;
search_ann = int_search(allocation, input_order, indomain_min);

solve :: search_ann maximize freeTanks;