include "cumulative.mzn";

int: jobs;
int: last_job = jobs;
set of int: JOBS = 1..jobs;
int: nb_ressource;
set of int: RESSOURCES = 1..nb_ressource;

array[RESSOURCES] of 0..100: max_ressources;
array[JOBS] of 0..100: duration;

array[JOBS, RESSOURCES] of 0..100: ressources;
array[int, 1..2] of int: precedence;
int: maxtime = sum(duration);
int: DEADLINE;

%%% DEFAULT MODEL VARS %%%
array[JOBS] of var 0..maxtime: start;
var int: obj;

%%% ACTIVATION VARS %%%
% array[RESSOURCES] of var bool: activated_max_ressources::add_to_output;
% array[JOBS] of var bool: activated_duration::add_to_output;
% array[JOBS, RESSOURCES] of var bool: activated_ressources::add_to_output;

%%% CONSTRAINT ACTIVATION VARS %%%
array[RESSOURCES] of var bool: active_constraints_Cumulative ::add_to_output;
array[index_set_1of2(precedence)] of var bool: active_constraints_Precedence ::add_to_output;


%%% OBJECTIVE CONSTRAINT %%%
int: CONSTRAINTS = length(active_constraints_Cumulative) + length(active_constraints_Precedence);
array[1..CONSTRAINTS] of var bool: active_constraints = active_constraints_Cumulative ++ active_constraints_Precedence;


%%% LINKING ACTIVATION VARS AND CONSTRAINT %%%
% constraint :: "Cumulative" forall(r in RESSOURCES)(not active_constraints_Cumulative[r] -> activated_max_ressources[r] /\ forall(j in JOBS where ressources[j,r] > 0)(activated_duration[j] /\ activated_ressources[j, r]));

% constraint :: "Precedence" forall(p in index_set_1of2(precedence))(not active_constraints_Precedence[p] -> activated_duration[precedence[p,1]]);

%%% HARD CONSTRAINTS %%%
constraint ::"hard deadline" obj = start[last_job];
constraint ::"hard deadline" obj <= DEADLINE;

%%% ACTIVABLE CONSTRAINTS RECONSTRUCTED %%%
constraint :: "Cumulative" forall(r in RESSOURCES)(active_constraints_Cumulative[r] -> 
    cumulative([start[j] | j in JOBS where ressources[j, r] > 0], 
               [duration[j] | j in JOBS where ressources[j, r] > 0],
               [ressources[j, r] | j in JOBS where ressources[j, r] > 0],
               max_ressources[r]));
constraint :: "Precedence" forall(p in index_set_1of2(precedence))(active_constraints_Precedence[p] -> 
         (start[precedence[p, 1]] + duration[precedence[p,1]] <= start[precedence[p, 2]]));
         
% constraint forall(p in index_set_1of2(precedence))(active_constraints_Precedence[p]);

%%% SOLVE %%%
ann: search_ann;
search_ann = bool_search(active_constraints, input_order, indomain_max);
% solve :: search_ann maximize sum(active_constraints);

% constraint active_constraints_Cumulative[3] = true;

solve :: search_ann maximize sum(active_constraints_Cumulative) + sum(active_constraints_Precedence);