include "at_least.mzn";

int: numCargos;
int: numTanks;

array[1..numTanks] of 0..1500: capacities ::add_to_output;
array[1..numTanks] of set of int: neighbours;
array[1..numTanks] of set of int: impossibleCargos;
array[1..numCargos] of 0..7500: volumeToShip ::add_to_output;
array[int] of set of int: incompatibilities;
int: FREE_TANKS;

%%% If the data can be modified by solver %%%
array[1..numTanks] of bool: soft_capacities;
array[1..numCargos] of bool: soft_volumeToShip;

%%% New value for data %%%
array[1..numTanks] of var 0..1500: var_capacities ::add_to_output;
array[1..numCargos] of var 0..7500: var_volumeToShip ::add_to_output;

%%% Calculated constant now var %%%


%%% MAIN VARIABLES %%%
array[1..numTanks] of var 0..numCargos: allocation ::add_to_output;
var 0..numTanks: freeTanks;

%%% LINKING VAR DATA TO DATA CONSTRAINTS %%%
constraint forall(n in 1..numTanks)(if soft_capacities[n] then var_capacities[n] >= capacities[n] else var_capacities[n] = capacities[n] endif);
constraint forall(n in 1..numCargos)(if soft_volumeToShip[n] then var_volumeToShip[n] <= volumeToShip[n] else var_volumeToShip[n] = volumeToShip[n] endif);

%%% CONSTRAINTS %%%
constraint :: "hard" forall(t in 1..numTanks)(forall(ic in impossibleCargos[t]) (allocation[t] != ic));
constraint :: "hard" forall(t in 1..numTanks)(forall(n in neighbours[t])(forall(i in incompatibilities)(if allocation[t] == i[1] then allocation[n]  != i[2] endif)));
constraint ::"Volumes" forall(c in 1..numCargos)(sum(t in 1..numTanks where allocation[t] = c)(var_capacities[t]) >= var_volumeToShip[c]);
constraint :: "hard infeasibility" freeTanks >= FREE_TANKS;

%%% SOLVE %%%
constraint :: "objective" freeTanks = count(allocation, 0);
var int: diff_capacities::add_to_output;
var int: diff_volumeToShip::add_to_output;
constraint diff_capacities = sum(n in 1..numTanks)(abs(var_capacities[n] - capacities[n]));
constraint diff_volumeToShip = sum(n in 1..numCargos)(abs(var_volumeToShip[n] - volumeToShip[n]));

var 0..500000: score = diff_capacities + diff_volumeToShip*2;
ann: search_ann = int_search([diff_volumeToShip, diff_capacities],input_order, indomain_min);
solve:: search_ann minimize score;