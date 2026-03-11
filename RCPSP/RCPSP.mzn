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

array[JOBS] of var 0..maxtime: start;
int: maxtime = sum(duration);
int: DEADLINE;

var int: obj;
constraint ::"hard deadline" obj = start[last_job];
constraint ::"hard deadline" obj <= DEADLINE;

constraint :: "Cumulative" forall(r in RESSOURCES)(
    cumulative([start[j] | j in JOBS where ressources[j, r] > 0], 
               [duration[j] | j in JOBS where ressources[j, r] > 0],
               [ressources[j, r] | j in JOBS where ressources[j, r] > 0],
               max_ressources[r]));

constraint :: "Precedence" forall(p in index_set_1of2(precedence))(
         (start[precedence[p, 1]] + duration[precedence[p,1]] <= start[precedence[p, 2]]));


search_ann = int_search(start, smallest, indomain_min);
ann: search_ann;

solve:: search_ann minimize obj;