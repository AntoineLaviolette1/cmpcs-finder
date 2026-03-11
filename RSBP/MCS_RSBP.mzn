% Parameters
par int: n_shifts;
par int: n_employees;
par int: n_expertises;
array[EMPLOYEE] of par 0..500: contract;
array[EMPLOYEE] of par set of EXPERTISE: employee_expertises;
array[SHIFT] of par EXPERTISE: req_expertise;
array[SHIFT] of par 0..450: start_time;
array[SHIFT] of par 0..500: stop_time;
par int: time_units_per_hour;
par set of int: SHIFT     = 1..n_shifts;
par set of int: EMPLOYEE  = 1..n_employees;
par set of int: EXPERTISE = 1..n_expertises;
int: n2_shifts = n_shifts * n_shifts;
int: n_shifts_e = n_shifts * n_employees;

int: MAX_DIFF; 

% Validations
include "sort.mzn";
constraint :: "HARD" assert(start_time=sort(start_time), "Start times should be sorted");

%%% DEFAULT MODEL VARS %%%
array[EMPLOYEE, SHIFT] of var bool: assigned :: output;
array[EMPLOYEE] of var int: contract_diff = [ sum (s in SHIFT) (assigned[e, s]*(stop_time[s]-start_time[s])) - contract[e] | e in EMPLOYEE ];
var int: number_assigned_shifts = sum (e in EMPLOYEE, s in SHIFT) (assigned[e, s]);
var int: summed_abs_contract_diff = sum (e in EMPLOYEE) (abs(contract_diff[e]));
% par int: W = 1 + max(max (e in EMPLOYEE) (contract[e]), max (s in SHIFT) (stop_time[s] - start_time[s])); % Weight factor for objective to be lexicographical
% var int: objective = W*number_assigned_shifts - summed_abs_contract_diff;

% Functions
function bool: overlapping(SHIFT: s1, SHIFT: s2) = start_time[s1] < stop_time[s2] /\ start_time[s2] < stop_time[s1];
function par bool: identical_shifts(SHIFT: s1, SHIFT: s2) = start_time[s1] = start_time[s2] /\ stop_time[s1] = stop_time[s2] /\ req_expertise[s1] = req_expertise[s2];

%%% ACTIVATION VARS %%%
array[EMPLOYEE] of var bool: activated_contract::add_to_output;
array[SHIFT] of var bool: activated_start_time::add_to_output;
array[SHIFT] of var bool: activated_stop_time::add_to_output;
array[SHIFT] of var bool: activated_req_expertise::add_to_output;

%%% CONSTRAINT ACTIVATION VARS %%%
array[SHIFT] of var bool: active_constraints_No_double ::add_to_output;
array[SHIFT, SHIFT, EMPLOYEE] of var bool: active_constraints_No_overlap ::add_to_output;
array[EMPLOYEE, SHIFT] of var bool: active_constraints_Expertise ::add_to_output;
array[EMPLOYEE] of var bool: active_constraints_130 ::add_to_output;


%%% OBJECTIVE CONSTRAINT %%%
int: CONSTRAINTS = length(active_constraints_No_double) + length(active_constraints_No_overlap) + length(active_constraints_Expertise) + length(active_constraints_130);
array[1..CONSTRAINTS] of var bool: active_constraints = array1d(active_constraints_No_double) ++ array1d(active_constraints_No_overlap) ++ array1d(active_constraints_Expertise) ++ active_constraints_130;


%%% LINKING ACTIVATION VARS AND CONSTRAINT %%%
constraint :: "No_double"  forall (s in SHIFT) (not active_constraints_No_double[s] -> activated_start_time[s] /\ activated_stop_time[s]);

constraint :: "No_overlap" forall (s1, s2 in SHIFT where s1 < s2 /\ overlapping(s1, s2)) (forall (e in EMPLOYEE) (not active_constraints_No_overlap[s1, s2,e] -> activated_start_time[s1] /\ activated_start_time[s2] /\ activated_stop_time[s1] /\ activated_stop_time[s2] /\ activated_contract[e]));

constraint :: "Expertise" forall (e in EMPLOYEE, s in SHIFT where not (req_expertise[s] in employee_expertises[e])) (not active_constraints_Expertise[e,s] -> activated_req_expertise[s]); % might add employee expertise too

constraint :: "130" forall (e in EMPLOYEE, s in SHIFT where contract[e] > 0) (not active_constraints_130[e] -> activated_contract[e]);

%%% HARD CONSTRAINTS %%%
constraint :: "HARD" summed_abs_contract_diff <= MAX_DIFF;

%%% ACTIVABLE CONSTRAINTS RECONSTRUCTED %%%
constraint :: "No_double" forall (s in SHIFT) (active_constraints_No_double[s] -> sum (e in EMPLOYEE) (assigned[e, s]) <= 1);% No double assignments
constraint :: "No_overlap" forall (s1, s2 in SHIFT where s1 < s2 /\ overlapping(s1, s2)) (forall (e in EMPLOYEE) (active_constraints_No_overlap[s1, s2,e] -> assigned[e, s1] + assigned[e, s2] <= 1));
constraint :: "Expertise" forall (e in EMPLOYEE, s in SHIFT where not (req_expertise[s] in employee_expertises[e])) (active_constraints_Expertise[e,s] -> not assigned[e, s]);
constraint :: "130" forall (e in EMPLOYEE where contract[e] > 0) (active_constraints_130[e] -> (10 * sum (s in SHIFT) (assigned[e,s] * (stop_time[s] - start_time[s])) <= 13 * contract[e]));

%%% SOLVE %%%
ann: search_ann;
search_ann = bool_search(active_constraints, input_order, indomain_max);
% solve :: search_ann maximize sum(active_constraints);
solve :: search_ann minimize sum(activated_contract) + sum(activated_start_time) + sum(activated_stop_time) + sum(activated_req_expertise);