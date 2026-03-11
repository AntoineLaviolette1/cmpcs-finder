% Parameters
par int: n_shifts;
par int: n_employees;
par int: n_expertises;
array[EMPLOYEE] of par 0..500: contract::add_to_output;
array[EMPLOYEE] of par set of EXPERTISE: employee_expertises;
array[SHIFT] of par EXPERTISE: req_expertise::add_to_output;
array[SHIFT] of par 0..450: start_time::add_to_output;
array[SHIFT] of par 0..500: stop_time::add_to_output;
par int: time_units_per_hour;
par set of int: SHIFT     = 1..n_shifts;
par set of int: EMPLOYEE  = 1..n_employees;
par set of int: EXPERTISE = 1..n_expertises;

int: MAX_DIFF; 

% Validations
include "sort.mzn";
constraint :: "HARD" assert(start_time=sort(start_time), "Start times should be sorted");
% Functions
function var bool: overlapping(SHIFT: s1, SHIFT: s2) = var_start_time[s1] < var_stop_time[s2] /\ var_start_time[s2] < var_stop_time[s1];
function var bool: identical_shifts(SHIFT: s1, SHIFT: s2) = var_start_time[s1] = var_start_time[s2] /\ var_stop_time[s1] = var_stop_time[s2] /\ var_req_expertise[s1] = var_req_expertise[s2];

%%% If the data can be modified by solver %%%
array[EMPLOYEE] of bool: soft_contract;
array[SHIFT] of bool: soft_req_expertise;
array[SHIFT] of bool: soft_start_time;
array[SHIFT] of bool: soft_stop_time;

%%% New value for data %%%
array[EMPLOYEE] of var 0..500: var_contract ::add_to_output;
array[SHIFT] of var EXPERTISE: var_req_expertise ::add_to_output;
array[SHIFT] of var 0..450: var_start_time ::add_to_output;
array[SHIFT] of var 0..500: var_stop_time ::add_to_output;

%%% Calculated constant now var %%%


%%% MAIN VARIABLES %%%
array[EMPLOYEE, SHIFT] of var bool: assigned :: output;
array[EMPLOYEE] of var int: contract_diff = [ sum (s in SHIFT) (assigned[e, s]*(var_stop_time[s]-var_start_time[s])) - var_contract[e] | e in EMPLOYEE ];
var int: number_assigned_shifts = sum (e in EMPLOYEE, s in SHIFT) (assigned[e, s]);
var int: summed_abs_contract_diff = sum (e in EMPLOYEE) (abs(contract_diff[e]));
var int: W = 1 + max(max (e in EMPLOYEE) (var_contract[e]), max (s in SHIFT) (var_stop_time[s] - var_start_time[s])); % Weight factor for objective to be lexicographical
var int: objective = W*number_assigned_shifts - summed_abs_contract_diff;

%%% LINKING VAR DATA TO DATA CONSTRAINTS %%%
constraint forall(e in EMPLOYEE)(if soft_contract[e] then true else var_contract[e] = contract[e] endif);
constraint forall(s in SHIFT)(if soft_start_time[s] then true else var_start_time[s] = start_time[s] endif);
constraint forall(s in SHIFT)(if soft_stop_time[s] then true else var_stop_time[s] = stop_time[s] endif);
constraint forall(s in SHIFT)(if soft_req_expertise[s] then var_req_expertise[s] <= req_expertise[s] else var_req_expertise[s] = req_expertise[s] endif);

%%% CONSTRAINTS %%%
constraint :: "HARD" forall (s in SHIFT) (sum (e in EMPLOYEE) (assigned[e, s]) <= 1);
constraint :: "No_overlap" forall (s1, s2 in SHIFT where s1 < s2 /\ overlapping(s1, s2)) (forall (e in EMPLOYEE) (assigned[e, s1] + assigned[e, s2] <= 1));
constraint :: "Expertise" forall (e in EMPLOYEE, s in SHIFT where not (var_req_expertise[s] in employee_expertises[e])) (not assigned[e, s]);
constraint :: "130" forall (e in EMPLOYEE where var_contract[e] > 0) (10 * sum (s in SHIFT) (assigned[e,s] * (var_stop_time[s] - var_start_time[s])) <= 13 * var_contract[e]);
constraint :: "HARD" symmetry_breaking_constraint(forall (s1, s2 in SHIFT where s1 < s2 /\ identical_shifts(s1, s2)) (sum (e in EMPLOYEE) (assigned[e, s2]) <= sum (e in EMPLOYEE) (assigned[e, s1])));

constraint :: "NEW" forall(s in 1..n_shifts -1)(var_start_time[s] <= var_start_time[s+1]);
constraint :: "HARD" summed_abs_contract_diff <= MAX_DIFF;


%%% SOLVE %%%
var int: diff_contract::add_to_output;
var int: diff_req_expertise::add_to_output;
var int: diff_start_time::add_to_output;
var int: diff_stop_time::add_to_output;
constraint diff_contract = sum(e in EMPLOYEE)(abs(var_contract[e] - contract[e]));
constraint diff_req_expertise = sum(s in SHIFT)(abs(var_req_expertise[s] - req_expertise[s]));
constraint diff_start_time = sum(s in SHIFT)(abs(var_start_time[s] - start_time[s]));
constraint diff_stop_time = sum(s in SHIFT)(abs(var_stop_time[s] - stop_time[s]));

var int: score = diff_contract*2 + diff_start_time + diff_stop_time + diff_req_expertise*3 ::add_to_output;
ann: search_ann = int_search([diff_req_expertise, diff_contract, diff_start_time, diff_stop_time],input_order, indomain_min);
solve:: search_ann minimize score;