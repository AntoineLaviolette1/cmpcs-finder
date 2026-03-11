include "cumulative.mzn";

int: jobs;
int: last_job = jobs;
set of int: JOBS = 1..jobs;
int: nb_ressource;
set of int: RESSOURCES = 1..nb_ressource;

array[RESSOURCES] of 0..100: max_ressources::add_to_output;
array[JOBS] of 0..100: duration::add_to_output;

array[JOBS, RESSOURCES] of 0..100: ressources::add_to_output;
array[int, 1..2] of int: precedence;
int: maxtime = sum(duration);
int: DEADLINE;

%%% If the data can be modified by solver %%%
array[RESSOURCES] of bool: soft_max_ressources;
array[JOBS] of bool: soft_duration;
array[JOBS, RESSOURCES] of bool: soft_ressources;

%%% New value for data %%%
array[RESSOURCES] of var 0..100: var_max_ressources ::add_to_output;
array[JOBS] of var 0..100: var_duration ::add_to_output;
array[JOBS, RESSOURCES] of var 0..100: var_ressources ::add_to_output;

%%% Calculated constant now var %%%


%%% MAIN VARIABLES %%%
array[JOBS] of var 0..maxtime: start;
var int: obj;

%%% LINKING VAR DATA TO DATA CONSTRAINTS %%%
constraint forall(r in RESSOURCES)(if soft_max_ressources[r] then var_max_ressources[r] >= max_ressources[r] else var_max_ressources[r] = max_ressources[r] endif);
constraint forall(j in JOBS)(if soft_duration[j] then var_duration[j] <= duration[j] else var_duration[j] = duration[j] endif);
constraint forall(j in JOBS,r in RESSOURCES)(if soft_ressources[j,r] then var_ressources[j,r] <= ressources[j,r] else var_ressources[j,r] = ressources[j,r] endif);

%%% CONSTRAINTS %%%

constraint :: "Cumulative" forall(r in RESSOURCES)(
    cumulative([start[j] | j in JOBS where ressources[j, r] > 0], 
               [var_duration[j] | j in JOBS where ressources[j, r] > 0],
               [var_ressources[j, r] | j in JOBS where ressources[j, r] > 0],
               var_max_ressources[r]));
constraint :: "Precedence" forall(p in index_set_1of2(precedence))(
         (start[precedence[p, 1]] + var_duration[precedence[p,1]] <= start[precedence[p, 2]]));

constraint ::"hard deadline" obj = start[last_job];
constraint ::"hard deadline" obj <= DEADLINE;
%%% SOLVE %%%
var int: diff_max_ressources::add_to_output;
var int: diff_duration::add_to_output;
var int: diff_ressources::add_to_output;
constraint diff_max_ressources = sum(r in RESSOURCES)(abs(var_max_ressources[r] - max_ressources[r]));
constraint diff_duration = sum(j in JOBS)(abs(var_duration[j] - duration[j]));
constraint diff_ressources = sum(j in JOBS,r in RESSOURCES)(abs(var_ressources[j,r] - ressources[j,r]));

var 0..10000: score = diff_max_ressources*5 + diff_duration*2 + diff_ressources;

ann: search_ann = int_search([diff_max_ressources,diff_duration,diff_ressources],input_order, indomain_min);
solve:: search_ann minimize score;