include "at_least.mzn";

int: numCargos;
int: numTanks;

array[1..numTanks] of 0..1500: capacities;
array[1..numTanks] of set of int: neighbours;
array[1..numTanks] of set of int: impossibleCargos;
array[1..numCargos] of 0..7500: volumeToShip;
array[int] of set of int: incompatibilities;

int: FREE_TANKS;

%%% DEFAULT MODEL VARS %%%
array[1..numTanks] of var 0..numCargos: allocation;
var 0..numTanks: freeTanks;

%%% ACTIVATION VARS %%%
array[1..numTanks] of var bool: activated_capacities::add_to_output;
array[1..numCargos] of var bool: activated_volumeToShip::add_to_output;

%%% CONSTRAINT ACTIVATION VARS %%%
array[1..numCargos] of var bool: active_constraints_Volumes ::add_to_output;


%%% OBJECTIVE CONSTRAINT %%%
int: CONSTRAINTS = length(active_constraints_Volumes);
array[1..CONSTRAINTS] of var bool: active_constraints = active_constraints_Volumes;


%%% LINKING ACTIVATION VARS AND CONSTRAINT %%%
constraint ::"Volumes" forall(c in 1..numCargos)(not active_constraints_Volumes[c] -> activated_volumeToShip[c] /\ forall(t in 1..numTanks)(activated_capacities[t]));

%%% HARD CONSTRAINTS %%%
constraint :: "hard" forall(t in 1..numTanks)(forall(ic in impossibleCargos[t]) (allocation[t] != ic));
constraint :: "hard" forall(t in 1..numTanks)(forall(n in neighbours[t])(forall(i in incompatibilities)(if allocation[t] == i[1] then allocation[n]  != i[2] endif)));
constraint :: "hard infeasibility" freeTanks >= FREE_TANKS;

%%% ACTIVABLE CONSTRAINTS RECONSTRUCTED %%%
constraint ::"Volumes" forall(c in 1..numCargos)(active_constraints_Volumes[c] -> sum(t in 1..numTanks where allocation[t] = c)(capacities[t]) >= volumeToShip[c]);

%%% SOLVE %%%
constraint :: "objective" freeTanks = count(allocation, 0);
ann: search_ann;
search_ann = bool_search(active_constraints, input_order, indomain_max);
% solve :: search_ann maximize sum(active_constraints)*(numCargos+numTanks) - sum(activated_volumeToShip) - sum(activated_capacities);
solve :: search_ann minimize sum(activated_volumeToShip) + sum(activated_capacities);
