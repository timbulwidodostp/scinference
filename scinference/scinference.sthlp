{smcl}
{* *! version 0.1.0 29jun2026}{...}
{vieweralsosee "[R] synth" "help synth"}{...}
{vieweralsosee "[R] regress" "help regress"}{...}
{vieweralsosee "[R] ttest" "help ttest"}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{hi:scinference} {hline 2}}Conformal and t-test inference for synthetic-control designs{p_end}
{p2colreset}{...}

{title:Syntax}

{p 8 17 2}
{cmd:scinference} {it:treated_var control_vars}
{ifin}{cmd:,} {cmd:t0(}{it:#}{cmd:)} {cmd:t1(}{it:#}{cmd:)}
[{cmd:inference(}{it:method}{cmd:)}
 {cmd:alpha(}{it:#}{cmd:)}
 {cmd:ci}
 {cmd:theta0(}{it:numlist}{cmd:)}
 {cmd:estimation(}{it:method}{cmd:)}
 {cmd:permutation(}{it:method}{cmd:)}
 {cmd:cigrid(}{it:numlist}{cmd:)}
 {cmd:nperm(}{it:#}{cmd:)}
 {cmd:lseitype(}{it:#}{cmd:)}
 {cmd:k(}{it:#}{cmd:)}
 {cmd:quietly}]

{title:Description}

{pstd}
{cmd:scinference} implements conformal inference and cross-fit t-test procedures
for synthetic-control settings with a single treated unit and multiple control
units (donors). The command covers three counterfactual estimation methods
(DID, synthetic control, and constrained lasso), two permutation schemes
(moving-block and IID), and two inferential frameworks (conformal p-values
and t-test confidence intervals).

{pstd}
The conformal inference paths compute exact or approximate p-values for a
null treatment-effect trajectory {cmd:theta0()} by constructing a
counterfactual proxy from the control pool, computing residuals, and
applying either moving-block permutation (deterministic, exhaustive) or
IID permutation (randomized, {cmd:nperm()} draws). Pointwise confidence
intervals are obtained by grid-based test inversion: for each post-treatment
period, the command tests a grid of null values and retains those not
rejected at level {cmd:alpha()}.

{pstd}
The t-test inference paths implement cross-fitting with {cmd:k()} folds.
Each fold trains the counterfactual proxy on a subset of pre-treatment
periods and evaluates the out-of-fold treatment effect. The command then
reports the average treatment effect on the treated (ATT), its standard
error, and a t-based confidence interval with {cmd:k()-1} degrees of
freedom.

{pstd}
The implementation follows the conformal inference sources in Chernozhukov,
W{"u}thrich, and Zhu (2018, 2021) and the debiased ATT t-test source in
Chernozhukov, W{"u}thrich, and Zhu (2026). The Stata package is self-contained.  The command does
not use R as a runtime dependency and does not use Python as a runtime
dependency.  R and Python reference calculations appear only in the manuscript
replication materials, where selected returned Stata quantities are compared
with fixed inputs and the full tolerances and comparison inventories are kept
in archived outputs. Those checks support the documented returned-result
contract under specified inputs; they do not certify every possible design,
panel size, or external reference package.

{title:Data layout and reporting contract}

{pstd}
{cmd:scinference} is not a postestimation command that reads hidden state from
another synthetic-control command.  The analysis do-file must pass a
time-ordered window directly to {cmd:scinference}.  The first variable in the
varlist is the treated outcome, and the remaining variables are donor or control
outcome series.  The marked sample, after any {cmd:if} or {cmd:in} qualifier,
must contain the {cmd:t0()} pre-treatment observations first and the
{cmd:t1()} post-treatment observations second.

{pstd}
This layout makes the reporting row explicit.  Upstream commands or ordinary
Stata code may construct the treated-plus-donor series, choose the donor pool,
or select the intervention date, but {cmd:scinference} reruns the selected DID,
SC, or constrained-lasso counterfactual proxy on the variables supplied in the
call.  A successful call then leaves the p-value, interval, ATT, fold metadata,
and diagnostics in {cmd:r()}, so table code can read named returned quantities
instead of parsing displayed log output.

{pstd}
This layout also defines the bridge from existing synthetic-control design
commands.  Use those commands, or ordinary Stata code, to decide the treated
unit, donor pool, intervention date, predictor set, and diagnostic checks.  Then
materialize the final treated and donor outcome series and pass that
time-ordered window to {cmd:scinference}.  The current command does not import
fitted weights or hidden postestimation state from another command; it fits the
selected DID, SC, or constrained-lasso proxy inside the reporting call.  A
future externally supplied counterfactual-path option would need its own
documented fixed-path contract and returned diagnostics.

{pstd}
Every successful call stores the parsed command context in {cmd:r()}: the
inferential branch, estimator, permutation method when relevant, window length,
level, fold count, and IID draw count.  In practice this means
{cmd:r(inference_method)}, {cmd:r(estimation_method)},
{cmd:r(permutation_method)}, {cmd:r(T0)}, {cmd:r(T1)}, {cmd:r(alpha)},
{cmd:r(K)}, and {cmd:r(n_perm)} travel with the statistic, so table code can report
the returned statistic together with the option context.

{title:Options}

{phang}
{cmd:t0(}{it:#}{cmd:)} specifies the number of pre-treatment periods. This
must be a positive integer. The marked sample (after any {cmd:if} or {cmd:in}
qualifier) must contain exactly {cmd:t0()} + {cmd:t1()} observations. For
t-test inference, {cmd:t0()} must be at least as large as {cmd:k()} to allow
cross-fitting.

{phang}
{cmd:t1(}{it:#}{cmd:)} specifies the number of post-treatment periods. This
must be a positive integer. The command assumes that the first {cmd:t0()}
observations in the marked sample are pre-treatment and the next
{cmd:t1()} observations are post-treatment. Extra marked observations are not
discarded silently; restrict the sample before calling if the analysis window is
larger than {cmd:t0()} + {cmd:t1()}. No time variable is required; the ordering
is implicit in the data layout.

{phang}
{cmd:alpha(}{it:#}{cmd:)} specifies the test size for confidence intervals.
The default is {cmd:0.1}, corresponding to pointwise 90 percent intervals.
The value must be strictly between 0 and 1. Explicit {cmd:alpha()} is only
allowed with conformal {cmd:ci} or {cmd:inference(ttest)}. A conformal
p-value call without {cmd:ci} has no interval level, so explicit
{cmd:alpha()} fails with return code 198 rather than being ignored.

{phang}
{cmd:inference(}{it:method}{cmd:)} specifies {cmd:conformal} or
{cmd:ttest}. The default is {cmd:conformal}. Explicit empty
{cmd:inference()} fails clearly with return code 198 instead of silently
selecting the default. The choice determines the inferential framework:
conformal inference reports p-values for a specified null trajectory,
while t-test inference reports ATT and confidence intervals.

{phang}
{cmd:estimation(}{it:method}{cmd:)} specifies the counterfactual estimation
method. For conformal inference, allowed values are {cmd:did}
(difference-in-differences), {cmd:sc} (synthetic control), or {cmd:classo}
(constrained lasso). For t-test inference, only {cmd:did} and {cmd:sc} are
allowed. The default is {cmd:sc}. Explicit empty {cmd:estimation()} fails
clearly.

{pmore}
The DID estimator computes the counterfactual as the average of control
units (equal weighting). The SC estimator solves a constrained least-squares
problem to find nonnegative weights summing to one that minimize pre-treatment
fit. The CLASSO estimator adds an L1 penalty on the slope coefficients and
allows an intercept, implemented via a constrained lasso formulation.

{phang}
{cmd:permutation(}{it:method}{cmd:)} specifies the permutation scheme for
conformal inference: {cmd:mb} (moving-block) or {cmd:iid} (independent and
identically distributed). The default is {cmd:mb}. {cmd:permutation()} is
not allowed empty or with {cmd:inference(ttest)} because t-test inference
does not use permutation draws.

{pmore}
Moving-block permutation is deterministic and exhaustive: it considers all
{cmd:t0()} + {cmd:t1()} circular shifts of the residual series and computes
the exact p-value. IID permutation draws {cmd:nperm()} random permutations
(with replacement) of absolute residuals and applies the standard continuity
correction: {cmd:(1 + #extreme) / (nperm + 1)}. Set {cmd:set seed} before
calling for reproducible IID results.

{phang}
{cmd:theta0(}{it:numlist}{cmd:)} specifies the null treatment-effect value
used by conformal inference. It may be a scalar (constant effect across all
post-treatment periods) or a list with length {cmd:t1()} (heterogeneous
effect trajectory). Explicit empty {cmd:theta0()} and missing values such as
{cmd:theta0(.)}, {cmd:theta0(.a)}, or embedded missing tokens fail clearly
with return code 198. The default is {cmd:theta0(0)} (sharp null of no
effect). {cmd:theta0()} is not allowed with {cmd:inference(ttest)} because
the t-test path reports cross-fit ATT and its confidence interval.

{phang}
{cmd:ci} requests pointwise confidence intervals for the implemented DID, SC,
and constrained-lasso conformal paths. {cmd:cigrid()} is required when
{cmd:ci} is specified for conformal inference. The command inverts the
conformal test at each post-treatment period: for each grid point, it tests
whether that null value is compatible with the data at level {cmd:alpha()},
and the confidence interval is the set of non-rejected values. For t-test
inference, scalar ATT confidence intervals are always reported; {cmd:ci} is
accepted there but does not request grid inversion.

{phang}
{cmd:cigrid(}{it:numlist}{cmd:)} supplies the grid of null values tested for
pointwise conformal confidence-interval inversion. {cmd:cigrid()} requires
{cmd:ci} and is only allowed with {cmd:inference(conformal)}. Explicit
empty {cmd:cigrid()} and missing values such as {cmd:cigrid(.)} or
{cmd:cigrid(.a)}, including embedded missing tokens, fail clearly with
return code 198. The grid should cover a plausible range for the treatment
effect; a typical choice is {cmd:cigrid(-5(0.5)5)} for moderate effects or
{cmd:cigrid(-10(1)10)} for larger effects. Finer grids yield more precise
intervals but increase computation time. When {cmd:ci} is combined with
{cmd:permutation(iid)}, IID draws affect only the overall conformal p-value;
pointwise grid inversion remains the deterministic single-period
residual-rank calculation.

{phang}
{cmd:nperm(}{it:#}{cmd:)} specifies the number of random draws for
{cmd:permutation(iid)} conformal inference. The default is {cmd:5000}; the
value must be positive. Moving-block conformal inference does not use this
draw count, so explicit {cmd:nperm()} is allowed only with
{cmd:permutation(iid)}. Explicit {cmd:nperm()} is not allowed with
{cmd:inference(ttest)} because t-test inference does not use permutation
draws. Larger {cmd:nperm()} yields more stable p-values but increases
computation time; 5,000 draws typically provide 3-digit precision.

{phang}
{cmd:k(}{it:#}{cmd:)} specifies the number of cross-fitting folds for
t-test inference. It must be an integer greater than 1 and no larger than
{cmd:t0()}. The default is {cmd:k(2)}. {cmd:k()} is not allowed with
{cmd:inference(conformal)} because conformal inference does not use
cross-fitting folds. The command sets
{cmd:r = min(floor(t0()/k()), t1())} and partitions the last {cmd:k()*r}
pre-treatment periods into {cmd:k()} contiguous holdout blocks of size
{cmd:r}. Larger {cmd:k()} provides more degrees of freedom for the
t-distribution, but may reduce the fold size and the pre-treatment sample
available for each fold-specific fit; check {cmd:r(fold_size)} after the call.

{phang}
{cmd:lseitype(}{it:#}{cmd:)} is accepted for solver compatibility with the
reference package surface. The current Stata implementation supports only
{cmd:lseitype(1)} with its fixed internal synthetic-control solver; other
values fail clearly with return code 198 rather than silently changing
solver semantics. {cmd:lseitype()} is only allowed with {cmd:estimation(sc)}
because DID and constrained-lasso estimation do not use the synthetic-control
solver type.

{phang}
{cmd:quietly} suppresses the displayed result summary. When specified, the
command produces no interactive output but still stores all results in
{cmd:r()}. Error messages are never suppressed. This option is useful in
scripted workflows and loops where only the returned scalars and matrices
are needed. Progress messages for large CI grids are also suppressed under
{cmd:quietly}.

{title:Stored Results}

{pstd}
{cmd:scinference} stores the following in {cmd:r()}:{p_end}

{synoptset 24 tabbed}{...}
{col 5}{hi:Command context (always stored)}
{synoptspace}
{synopt:{cmd:r(inference_method)}}string: inference branch ({cmd:"conformal"} or {cmd:"ttest"}){p_end}
{synopt:{cmd:r(estimation_method)}}string: counterfactual proxy method ({cmd:"did"}, {cmd:"sc"}, or {cmd:"classo"}){p_end}
{synopt:{cmd:r(permutation_method)}}string: permutation scheme ({cmd:"mb"} or {cmd:"iid"}){p_end}
{synopt:{cmd:r(T0)}}integer: number of pre-treatment periods{p_end}
{synopt:{cmd:r(T1)}}integer: number of post-treatment periods (= T*){p_end}
{synopt:{cmd:r(alpha)}}real: test size for confidence intervals (default 0.1){p_end}
{synopt:{cmd:r(K)}}integer: number of cross-fitting folds (t-test only){p_end}
{synopt:{cmd:r(n_perm)}}integer: number of IID permutation draws (IID conformal only){p_end}
{synoptend}{...}

{pstd}
{hi:Conformal inference results} (all estimation methods){p_end}

{synoptset 24 tabbed}{...}
{col 5}{hi:Scalars}
{synoptspace}
{synopt:{cmd:r(p_val)}}conformal p-value for the null trajectory {cmd:theta0()}.
    Moving-block: p = (1/T) sum_j 1(S(u_pi_j) >= S(u_hat)),
    where the sum is over all T = T0 + T1 circular block shifts.
    IID: p = (1 + #(S(u_pi) >= S(u_hat))) / (nperm + 1).
    Source: CWZ (2021), eq. (2.5).{p_end}
{synopt:{cmd:r(observed_stat)}}observed test statistic S(u_hat) = (1/T1) sum_(t=T0+1)^T |u_hat_t|.
    Source: CWZ (2021), Section 2.2, with q = 1.{p_end}
{synoptend}{...}

{pstd}
For {cmd:permutation(mb)}:{p_end}
{synoptset 24 tabbed}{...}
{synopt:{cmd:r(block_stat_min)}}minimum of S across all T block permutations{p_end}
{synopt:{cmd:r(block_stat_max)}}maximum of S across all T block permutations{p_end}
{synoptend}{...}

{pstd}
For {cmd:permutation(iid)}:{p_end}
{synoptset 24 tabbed}{...}
{synopt:{cmd:r(iid_stat_min)}}minimum of S across {cmd:nperm()} random permutations{p_end}
{synopt:{cmd:r(iid_stat_max)}}maximum of S across {cmd:nperm()} random permutations{p_end}
{synopt:{cmd:r(iid_extreme_count)}}count of IID draws with S(u_pi) >= S(u_hat){p_end}
{synoptend}{...}

{pstd}
{hi:Estimator-specific diagnostics}{p_end}

{pstd}
DID diagnostics (pre-treatment centered residuals u_hat_t = Y_1t - mu_hat - Y_bar_0t):{p_end}
{synoptset 24 tabbed}{...}
{synopt:{cmd:r(did_resid_sum)}}sum of residuals (should be near 0){p_end}
{synopt:{cmd:r(did_resid_mean)}}mean of residuals{p_end}
{synopt:{cmd:r(did_resid_max_abs)}}max |u_hat_t|, largest absolute residual{p_end}
{synoptend}{...}

{pstd}
SC diagnostics (residuals from w_hat solving eq. 2.7 in CWZ 2021):{p_end}
{synoptset 28 tabbed}{...}
{synopt:{cmd:r(sc_resid_sum)}}sum of SC residuals{p_end}
{synopt:{cmd:r(sc_resid_mean)}}mean of SC residuals{p_end}
{synopt:{cmd:r(sc_resid_max_abs)}}max |u_hat_t|{p_end}
{synopt:{cmd:r(sc_objective)}}sum of squared residuals: sum_t (Y_1t - sum_j w_j Y_jt)^2{p_end}
{synopt:{cmd:r(sc_weight_sum)}}sum of estimated weights (should equal 1){p_end}
{synopt:{cmd:r(sc_weight_min)}}minimum weight (should be >= 0){p_end}
{synopt:{cmd:r(sc_solver_max_iter)}}Frank-Wolfe iterations used{p_end}
{synopt:{cmd:r(sc_solver_max_delta)}}max absolute weight change at convergence{p_end}
{synoptend}{...}

{pstd}
CLASSO diagnostics (slopes b_hat from eq. 2.8 in CWZ 2021):{p_end}
{synoptset 28 tabbed}{...}
{synopt:{cmd:r(classo_resid_sum)}}sum of constrained-lasso residuals{p_end}
{synopt:{cmd:r(classo_resid_mean)}}mean of constrained-lasso residuals{p_end}
{synopt:{cmd:r(classo_resid_max_abs)}}max |u_hat_t|{p_end}
{synopt:{cmd:r(classo_objective)}}sum of squared residuals: sum_t (Y_1t - mu_hat - sum_j b_j Y_jt)^2{p_end}
{synopt:{cmd:r(classo_objective_gap)}}duality gap (optimality certificate; should be < 1e-6){p_end}
{synopt:{cmd:r(classo_intercept)}}estimated intercept mu_hat{p_end}
{synopt:{cmd:r(classo_slope_l1)}}L1 norm of slopes: ||b_hat||_1 (constraint: <= 1){p_end}
{synopt:{cmd:r(classo_slope_max_abs)}}max |b_j|{p_end}
{synopt:{cmd:r(classo_solver_max_iter)}}solver iterations used{p_end}
{synopt:{cmd:r(classo_solver_max_delta)}}max absolute slope change at convergence{p_end}
{synoptend}{...}

{pstd}
{hi:Conformal confidence intervals} (with {cmd:ci}){p_end}

{pstd}
Pointwise (1-alpha) CI at period t is the set of theta^0 values not rejected
by the conformal test at level alpha (Algorithm 1 in CWZ 2021):{p_end}

{synoptset 28 tabbed}{...}
{col 5}{hi:Matrices}
{synoptspace}
{synopt:{cmd:r(lb)}}lower bounds of pointwise CIs ({cmd:1 x T1} row vector){p_end}
{synopt:{cmd:r(ub)}}upper bounds of pointwise CIs ({cmd:1 x T1} row vector){p_end}
{synopt:{cmd:r(weights)}}estimated weights from the theta0(0) fit ({cmd:1 x J} row vector){p_end}
{synoptend}{...}
{synoptset 28 tabbed}{...}
{col 5}{hi:Scalars}
{synoptspace}
{synopt:{cmd:r(ci_grid_n)}}number of grid points tested{p_end}
{synopt:{cmd:r(ci_p_min)}}minimum p-value across all grid points and periods{p_end}
{synopt:{cmd:r(ci_p_max)}}maximum p-value across all grid points and periods{p_end}
{synoptend}{...}

{pstd}
SC CI solver diagnostics (one solve per grid point per period):{p_end}
{synoptset 28 tabbed}{...}
{synopt:{cmd:r(sc_ci_solver_max_iter)}}max iterations across all CI solves{p_end}
{synopt:{cmd:r(sc_ci_solver_max_delta)}}max weight delta across all CI solves{p_end}
{synopt:{cmd:r(sc_ci_weight_sum_min)}}min weight sum across CI solves{p_end}
{synopt:{cmd:r(sc_ci_weight_sum_max)}}max weight sum across CI solves{p_end}
{synopt:{cmd:r(sc_ci_weight_min)}}min individual weight across CI solves{p_end}
{synopt:{cmd:r(sc_ci_objective_min)}}min objective across CI solves{p_end}
{synopt:{cmd:r(sc_ci_objective_max)}}max objective across CI solves{p_end}
{synoptend}{...}

{pstd}
CLASSO CI solver diagnostics:{p_end}
{synoptset 32 tabbed}{...}
{synopt:{cmd:r(classo_ci_solver_max_iter)}}max iterations across all CI solves{p_end}
{synopt:{cmd:r(classo_ci_solver_max_delta)}}max slope delta across all CI solves{p_end}
{synopt:{cmd:r(classo_ci_slope_l1_min)}}min ||b||_1 across CI solves{p_end}
{synopt:{cmd:r(classo_ci_slope_l1_max)}}max ||b||_1 across CI solves{p_end}
{synopt:{cmd:r(classo_ci_slope_max_abs)}}max |b_j| across CI solves{p_end}
{synopt:{cmd:r(classo_ci_objective_min)}}min objective across CI solves{p_end}
{synopt:{cmd:r(classo_ci_objective_max)}}max objective across CI solves{p_end}
{synopt:{cmd:r(classo_ci_objective_gap_max)}}max duality gap across CI solves{p_end}
{synopt:{cmd:r(classo_ci_intercept_min)}}min intercept across CI solves{p_end}
{synopt:{cmd:r(classo_ci_intercept_max)}}max intercept across CI solves{p_end}
{synoptend}{...}

{pstd}
{hi:T-test inference results} (CWZ 2026, Section 2){p_end}

{synoptset 24 tabbed}{...}
{col 5}{hi:Scalars}
{synoptspace}
{synopt:{cmd:r(att)}}debiased ATT estimate: tau_hat = (1/K) sum_k tau_hat_k.
    Source: CWZ (2026), eq. (2.4).{p_end}
{synopt:{cmd:r(se)}}standard error: SE = sqrt(1 + Kr/T1) * sqrt(1/(K-1) sum_k (tau_k - tau_hat)^2) / sqrt(K).
    Source: CWZ (2026), below eq. (2.6).{p_end}
{synopt:{cmd:r(lb)}}lower confidence bound: tau_hat - t_{K-1}(1-alpha/2) * SE.
    Source: CWZ (2026), eq. (2.7).{p_end}
{synopt:{cmd:r(ub)}}upper confidence bound: tau_hat + t_{K-1}(1-alpha/2) * SE.
    Source: CWZ (2026), eq. (2.7).{p_end}
{synopt:{cmd:r(t_hat)}}t-statistic: t = tau_hat / SE.
    Under H0, T_K ~ t(K-1).
    Source: CWZ (2026), eq. (2.6).{p_end}
{synopt:{cmd:r(tau_hat)}}alias for {cmd:r(att)}{p_end}
{synopt:{cmd:r(se_hat)}}alias for {cmd:r(se)}{p_end}
{synopt:{cmd:r(ci_df)}}degrees of freedom: K - 1{p_end}
{synopt:{cmd:r(fold_size)}}periods per holdout fold: r = min(floor(T0/K), T1){p_end}
{synoptend}{...}
{synoptset 24 tabbed}{...}
{col 5}{hi:Matrices}
{synoptspace}
{synopt:{cmd:r(weights)}}full-sample SC or DID weights ({cmd:1 x J} row vector){p_end}
{synopt:{cmd:r(tau_vec)}}fold-specific ATT estimates tau_hat_k ({cmd:1 x K} row vector).
    Source: CWZ (2026), eq. (2.3).{p_end}
{synoptend}{...}

{pstd}
SC t-test solver diagnostics (one solve per fold + full sample):{p_end}
{synoptset 28 tabbed}{...}
{synopt:{cmd:r(sc_solver_max_iter)}}max iterations across fold solves{p_end}
{synopt:{cmd:r(sc_solver_max_delta)}}max weight delta across fold solves{p_end}
{synopt:{cmd:r(sc_weight_sum_min)}}min weight sum across fold solves{p_end}
{synopt:{cmd:r(sc_weight_sum_max)}}max weight sum across fold solves{p_end}
{synopt:{cmd:r(sc_weight_min)}}min individual weight across fold solves{p_end}
{synoptend}{...}

{pstd}
{hi:Algorithm diagnostics:} The SC solver uses Frank-Wolfe with active-set
updates. Convergence threshold: Frank-Wolfe gap < {cmd:1e-10} or max
{cmd:1000} iterations. Weight constraints: sum to 1, nonnegative
(tolerance {cmd:-1e-8}). CLASSO adds L1 constraint (slope norm <= {cmd:1})
and duality gap < {cmd:1e-6}. Failed convergence or degenerate fold effects
(standard error <= 0) fail with return code 498.

{pstd}
{hi:Performance notes:} DID confidence-interval inversion uses a vectorized
algorithm that computes all grid-point p-values simultaneously via matrix
operations rather than iterating over individual grid values. SC and CLASSO
CI paths require solving a separate optimization for each grid point.
When {cmd:cigrid()} contains more than 100 values, the command displays a
progress message unless {cmd:quietly} is specified.

{pstd}
{hi:Example return list} (after conformal SC with {cmd:ci}):

{phang2}{cmd:. return list}{p_end}
{phang2}{cmd:scalars:}{p_end}
{phang2}{cmd:  r(sc_ci_objective_max) = ...}{p_end}
{phang2}{cmd:  r(sc_ci_objective_min) = ...}{p_end}
{phang2}{cmd:  r(sc_ci_weight_min)   = ...}{p_end}
{phang2}{cmd:  r(sc_ci_weight_sum_max) = ...}{p_end}
{phang2}{cmd:  r(sc_ci_weight_sum_min) = ...}{p_end}
{phang2}{cmd:  r(ci_p_max)           = ...}{p_end}
{phang2}{cmd:  r(ci_p_min)           = ...}{p_end}
{phang2}{cmd:  r(ci_grid_n)          = ...}{p_end}
{phang2}{cmd:  r(observed_stat)      = ...}{p_end}
{phang2}{cmd:  r(p_val)              = ...}{p_end}
{phang2}{cmd:  r(n_perm)             = ...}{p_end}
{phang2}{cmd:  r(K)                  = ...}{p_end}
{phang2}{cmd:  r(T1)                 = ...}{p_end}
{phang2}{cmd:  r(T0)                 = ...}{p_end}
{phang2}{cmd:  r(alpha)              = ...}{p_end}
{phang2}{cmd:macros:}{p_end}
{phang2}{cmd:  r(permutation_method)  = "mb"}{p_end}
{phang2}{cmd:  r(estimation_method)   = "sc"}{p_end}
{phang2}{cmd:  r(inference_method)    = "conformal"}{p_end}
{phang2}{cmd:matrices:}{p_end}
{phang2}{cmd:  r(ub) : 1 x t1}{p_end}
{phang2}{cmd:  r(lb) : 1 x t1}{p_end}

{pstd}
{hi:Example return list} (after SC t-test inference):

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) inference(ttest) estimation(sc) k(3)}{p_end}
{phang2}{cmd:. return list}{p_end}
{phang2}{cmd:scalars:}{p_end}
{phang2}{cmd:  r(fold_size)          = ...}{p_end}
{phang2}{cmd:  r(ci_df)              = ...}{p_end}
{phang2}{cmd:  r(se_hat)             = ...}{p_end}
{phang2}{cmd:  r(tau_hat)            = ...}{p_end}
{phang2}{cmd:  r(t_hat)              = ...}{p_end}
{phang2}{cmd:  r(ub)                 = ...}{p_end}
{phang2}{cmd:  r(lb)                 = ...}{p_end}
{phang2}{cmd:  r(se)                 = ...}{p_end}
{phang2}{cmd:  r(att)                = ...}{p_end}
{phang2}{cmd:  r(K)                  = ...}{p_end}
{phang2}{cmd:  r(T1)                 = ...}{p_end}
{phang2}{cmd:  r(T0)                 = ...}{p_end}
{phang2}{cmd:  r(alpha)              = ...}{p_end}
{phang2}{cmd:macros:}{p_end}
{phang2}{cmd:  r(estimation_method)   = "sc"}{p_end}
{phang2}{cmd:  r(inference_method)    = "ttest"}{p_end}

{title:Interpreting rows}

{pstd}
Choose the reported row by inferential target before reading the estimator
label.  A conformal row reports compatibility of the supplied {cmd:theta0()}
path under the selected counterfactual proxy and permutation rule.  A
cross-fit t-test row reports a scalar average post-treatment effect with
fold-based uncertainty.  For conformal tables, keep the branch, estimator,
{cmd:theta0()}, permutation method, grid, level, {cmd:r(p_val)}, and any
endpoint matrices together.  For t-test tables, keep the branch, estimator,
{cmd:k()}, fold size, degrees of freedom, level, {cmd:r(att)}, {cmd:r(se)},
and interval endpoints together.

{pstd}
Diagnostics are part of the same reporting contract.  SC rows return weight,
objective, and solver diagnostics; constrained-lasso rows return feasibility,
objective-gap, and slope diagnostics; IID conformal rows return draw-count and
extreme-draw diagnostics; and t-test rows return fold metadata.  A failed
diagnostic stops the command rather than leaving a table-shaped placeholder.

{pstd}
Interactive output is a compact labeled result block showing the estimator,
inference mode, primary statistic, interval information when applicable, and
t-test fold metadata. For t-test inference, the displayed confidence-interval
level reflects {cmd:alpha()}. Machine-readable results are stored in {cmd:r()}.

{pstd}
The displayed result labels are stable so command logs remain easy to scan:

{phang2}{cmd:scinference results}{p_end}
{phang2}{cmd:  Estimator     : synthetic control}{p_end}
{phang2}{cmd:  Inference     : cross-fit t-test}{p_end}
{phang2}{cmd:  ATT           : ...}{p_end}
{phang2}{cmd:  SE            : ...}{p_end}
{phang2}{cmd:  90% CI        : [...]}{p_end}
{phang2}{cmd:  Folds         : ...}{p_end}

{title:Examples}

{pstd}
After installing the package and fetching ancillary files, a source-package
example can be run with:

{phang2}{cmd:. net get scinference, from("path/to/scinference-stata") replace}{p_end}
{phang2}{cmd:. findfile scinference_example_basic.do}{p_end}
{phang2}{cmd:. do "`r(fn)'"}{p_end}

{pstd}
The shipped example runs DID, SC,
and constrained-lasso moving-block conformal p-values; SC pointwise
conformal confidence-interval inversion; and DID/SC cross-fit t-test
inference with {cmd:k(3)}.  It demonstrates script-facing saved results:
{cmd:scinf_ex_did_p}, {cmd:scinf_ex_sc_p}, {cmd:scinf_ex_classo_p},
{cmd:scinf_ex_ci_grid_n}, {cmd:scinference_example_sc_ci_lb},
{cmd:scinference_example_sc_ci_ub}, {cmd:scinference_example_conf_pvals},
{cmd:scinference_example_sc_att}, {cmd:scinference_example_sc_se},
{cmd:scinference_example_sc_ci_width},
{cmd:scinference_example_sc_ttest_row}, and
{cmd:scinference_example_ttest_rows}.  These objects are copied from
{cmd:r()} for table code without parsing displayed output.

{pstd}
{hi:Example 1:} Basic conformal inference with all three estimators{p_end}

{phang2}{cmd:. use scinference_example_basic.dta, clear}{p_end}
{phang2}{cmd:. set seed 271828}{p_end}
{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(did)}{p_end}
{phang2}{cmd:. scalar did_p = r(p_val)}{p_end}
{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(sc)}{p_end}
{phang2}{cmd:. scalar sc_p = r(p_val)}{p_end}
{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(classo)}{p_end}
{phang2}{cmd:. scalar classo_p = r(p_val)}{p_end}

{pstd}
{hi:Example 2:} IID permutation with reproducible seed{p_end}

{phang2}{cmd:. set seed 12345}{p_end}
{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) permutation(iid) nperm(10000)}{p_end}
{phang2}{cmd:. display "IID p-value: " r(p_val)}{p_end}

{pstd}
{hi:Example 3:} Pointwise confidence intervals via grid inversion{p_end}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) ci cigrid(-5(0.5)5)}{p_end}
{phang2}{cmd:. matrix list r(lb)}{p_end}
{phang2}{cmd:. matrix list r(ub)}{p_end}
{phang2}{cmd:. display "Grid points tested: " r(ci_grid_n)}{p_end}

{pstd}
{hi:Example 4:} Cross-fit t-test inference{p_end}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) inference(ttest) estimation(sc) k(3)}{p_end}
{phang2}{cmd:. display "ATT: " r(att) " (SE: " r(se) ")"}{p_end}
{phang2}{cmd:. display "90% CI: [" r(lb) ", " r(ub) "]"}{p_end}
{phang2}{cmd:. display "Degrees of freedom: " r(ci_df)}{p_end}

{pstd}
{hi:Example 5:} Heterogeneous treatment effect trajectory{p_end}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) theta0(0 0.5 1 1.5 2 2.5)}{p_end}
{phang2}{cmd:. display "P-value for increasing effect: " r(p_val)}{p_end}

{pstd}
{hi:Example 6:} Accessing solver diagnostics{p_end}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(sc)}{p_end}
{phang2}{cmd:. display "SC weight sum: " r(sc_weight_sum)}{p_end}
{phang2}{cmd:. display "Solver iterations: " r(sc_solver_max_iter)}{p_end}
{phang2}{cmd:. display "Objective value: " r(sc_objective)}{p_end}

{pstd}
{hi:Example 7:} Inspecting the full saved-result contract{p_end}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(did) permutation(mb)}{p_end}
{phang2}{cmd:. return list}{p_end}

{pstd}
{it:Output:}{p_end}

{phang2}{txt}scalars:{p_end}
{phang2}     r(block_stat_max) =  {res}1.570043908390162{p_end}
{phang2}     r(block_stat_min) =  {res}.4008525875616837{p_end}
{phang2}      r(observed_stat) =  {res}1.570043908390162{p_end}
{phang2}              r(p_val) =  {res}.0416666666666667{p_end}
{phang2}  r(did_resid_max_abs) =  {res}.2616739847316937{p_end}
{phang2}     r(did_resid_mean) =  {res}5.55111512313e-17{p_end}
{phang2}      r(did_resid_sum) =  {res}1.33226762955e-15{p_end}
{phang2}             r(n_perm) =  {res}5000{p_end}
{phang2}                  r(K) =  {res}2{p_end}
{phang2}                 r(T1) =  {res}6{p_end}
{phang2}                 r(T0) =  {res}18{p_end}
{phang2}              r(alpha) =  {res}.1{p_end}
{phang2}{txt}macros:{p_end}
{phang2}    r(permutation_method) : {res}"mb"{p_end}
{phang2}    r(estimation_method) : {res}"did"{p_end}
{phang2}     r(inference_method) : {res}"conformal"{p_end}
{phang2}{txt}matrices:{p_end}
{phang2}              r(weights) :  {res}1 x 3{p_end}

{pstd}
The {cmd:r(weights)} matrix stores the equal DID weights (1/{it:J} for each
control).  With {cmd:estimation(sc)} or {cmd:estimation(classo)}, the matrix
stores the solved simplex or constrained-lasso weights.{p_end}

{title:Limitations}

{pstd}
The documented Stata surface covers one treated series with one or more
control series, positive {cmd:t0()} and {cmd:t1()}, DID/SC/constrained-lasso
conformal inference, pointwise conformal grid inversion, and DID/SC cross-fit
t-test inference. The Stata implementation does not use additional covariates,
does not implement constrained-lasso t-test inference, and does not make
performance claims across all panel sizes or data-generating processes.

{pstd}
The source-archive install path is the documented reviewer-facing path for the
current package files. Local install checks verify this Stata surface but do
not establish an SSC release or certify the external R or Python reference
packages as release candidates.

{pstd}
Invalid option combinations fail clearly with return code 198 when they fall
outside the documented Stata command contract.  Numerically unusable states,
including t-test calls
with no usable fold-effect dispersion, fail with return code 498 instead of
leaving table-shaped placeholder results.

{pstd}
The package is open-source.  Before a public release channel is confirmed,
install from the local source directory supplied with the Stata Journal
materials.

{title:Authors}

{pstd}
{it:Methodology:}{break}
Victor Chernozhukov (MIT){break}
Kaspar Wuthrich (UC San Diego){break}
Yinchu Zhu (University of Washington){p_end}

{pstd}
{it:Stata implementation:}{break}
Xuanyu Cai (City University of Macau), xuanyuCAI@outlook.com{break}
Wenli Xu (City University of Macau), wlxu@cityu.edu.mo{p_end}

{title:Methods and formulas}

{pstd}
The methods implemented by {cmd:scinference} follow Chernozhukov, W{"u}thrich,
and Zhu (2021, 2018, 2026). This section summarizes the implemented formulas.

{dlgtab:Counterfactual proxy estimation}

{pstd}
{hi:Difference-in-Differences (DID)}{p_end}

{pstd}
The DID model (CWZ 2021, Section 2.3.1):{p_end}

{p 8 8 2}
P_t^N = mu + (1/J) sum_(j=2)^(J+1) Y_jt{p_end}

{pstd}
The intercept mu is estimated as the sample mean of pre-treatment differences:{p_end}

{p 8 8 2}
mu_hat = (1/T) sum_(t=1)^T [ Y_1t^N - (1/J) sum_j Y_jt ]{p_end}

{pstd}
Counterfactual proxy:{p_end}

{p 8 8 2}
P_hat_t^N = mu_hat + (1/J) sum_(j=2)^(J+1) Y_jt{p_end}

{pstd}
{hi:Synthetic Control (SC)}{p_end}

{pstd}
The canonical SC model (CWZ 2021, Section 2.3.2, eq. 2.7):{p_end}

{p 8 8 2}
w_hat = argmin_w sum_(t=1)^T (Y_1t^N - sum_(j=2)^(J+1) w_j Y_jt)^2{break}
subject to: w_j >= 0, sum_(j=2)^(J+1) w_j = 1{p_end}

{pstd}
Counterfactual proxy:{p_end}

{p 8 8 2}
P_hat_t^N = sum_(j=2)^(J+1) w_hat_j Y_jt{p_end}

{pstd}
The solver uses a Frank-Wolfe algorithm with active-set updates. Convergence
is declared when the Frank-Wolfe duality gap < 1e-10 or after 1000 iterations.{p_end}

{pstd}
{hi:Constrained Lasso (CLASSO)}{p_end}

{pstd}
The constrained-lasso model (CWZ 2021, Section 2.3.2, eq. 2.8):{p_end}

{p 8 8 2}
(mu_hat, b_hat) = argmin_(mu, b) sum_(t=1)^T (Y_1t^N - mu - sum_(j=2)^(J+1) b_j Y_jt)^2{break}
subject to: ||b||_1 <= 1{p_end}

{pstd}
Counterfactual proxy:{p_end}

{p 8 8 2}
P_hat_t^N = mu_hat + sum_(j=2)^(J+1) b_hat_j Y_jt{p_end}

{pstd}
The constrained lasso nests both DID (b = (1/J,...,1/J)') and SC (mu = 0,
b >= 0) as special cases. It is implemented via auxiliary SC weights on the
centered problem with doubled variable dimension (positive and negative parts).{p_end}

{dlgtab:Conformal inference}

{pstd}
{hi:Residuals and test statistic} (CWZ 2021, Section 2.2){p_end}

{pstd}
Given the null trajectory theta^0, define the data under the null as
Y_1t^N = Y_1t - theta_t^0 for t > T0. Fit the chosen proxy on these data
and compute residuals:{p_end}

{p 8 8 2}
u_hat_t = Y_1t^N - P_hat_t^N,  t = 1, ..., T{p_end}

{pstd}
The test statistic with q = 1 (implemented default):{p_end}

{p 8 8 2}
S(u_hat) = (1/T1) sum_(t=T0+1)^T |u_hat_t|{p_end}

{pstd}
Source: CWZ (2021), Section 2.2. The package uses the unnormalized S_1 form
(sum of absolute post-treatment residuals) for computing ranks.{p_end}

{pstd}
{hi:Moving-block permutation p-value}{p_end}

{pstd}
The set of permutations Pi_arrow consists of T circular shifts (CWZ 2021, Section 2.2).
For each shift j = 0, 1, ..., T-1, the permutation pi_j maps observation i to
position (i + j) mod T. The block statistic is:{p_end}

{p 8 8 2}
S_j = sum_(s=j+1)^(j+T1) |u_hat_(s mod T)|{p_end}

{pstd}
The deterministic (exact) p-value:{p_end}

{p 8 8 2}
p = (1/T) sum_(j=0)^(T-1) 1(S_j >= S(u_hat)){p_end}

{pstd}
Source: CWZ (2021), eq. (2.5), using Pi = Pi_arrow.{p_end}

{pstd}
{hi:IID permutation p-value}{p_end}

{pstd}
The set of permutations Pi_all consists of all T! permutations. In practice,
nperm random permutations are drawn (with replacement) from Pi_all. For
each draw k, the absolute residuals are randomly shuffled and the last T1
values define the permuted statistic. The randomized p-value:{p_end}

{p 8 8 2}
p = (1 + sum_(k=1)^(nperm) 1(S(u_pi_k) >= S(u_hat))) / (nperm + 1){p_end}

{pstd}
Source: CWZ (2021), eq. (2.5), using Pi = Pi_all with Monte Carlo
approximation and continuity correction.{p_end}

{pstd}
{hi:Pointwise confidence intervals}{p_end}

{pstd}
For each post-treatment period t, the pointwise (1-alpha) confidence set is
constructed by test inversion (CWZ 2021, Algorithm 1):{p_end}

{p 8 8 2}
C_{1-alpha}(t) = {c -(} theta_t^0 in grid : p(theta_t^0) > alpha {c )-}{p_end}

{pstd}
For each candidate value theta_t^0 in {cmd:cigrid()}, the conformal test is
run with data imputed under H0: theta_t = theta_t^0, and the p-value is
computed. Values not rejected form the confidence set.{p_end}

{pstd}
The returned r(lb) and r(ub) are the min and max of the accepted grid values
for each period, giving an interval representation of the confidence set.{p_end}

{dlgtab:Debiased t-test for the ATT}

{pstd}
{hi:K-fold cross-fitting} (CWZ 2026, Section 2){p_end}

{pstd}
Partition the last K*r pre-treatment periods into K contiguous holdout blocks
H_1, ..., H_K, where r = min(floor(T0/K), T1).{p_end}

{pstd}
For each fold k = 1, ..., K, estimate weights w_hat_(k) using observations
in {c -(}1,...,T0{c )-} \ H_k (leave-fold-out), then compute the fold-specific
ATT estimate (CWZ 2026, eq. 2.3):{p_end}

{p 8 8 2}
tau_hat_k = (1/T1) sum_(t=T0+1)^T [Y_0t - sum_i w_hat_i,(k) Y_it]{break}
          - (1/r) sum_(t in H_k) [Y_0t - sum_i w_hat_i,(k) Y_it]{p_end}

{pstd}
The first term is the post-treatment SC estimator; the second term estimates
the bias of this estimator from the holdout period.{p_end}

{pstd}
{hi:Debiased ATT estimator} (CWZ 2026, eq. 2.4):{p_end}

{p 8 8 2}
tau_hat = (1/K) sum_(k=1)^K tau_hat_k{p_end}

{pstd}
{hi:Self-normalized standard error} (CWZ 2026, below eq. 2.6):{p_end}

{p 8 8 2}
sigma_hat = sqrt(1 + Kr/T1) * sqrt( 1/(K-1) sum_(k=1)^K (tau_hat_k - tau_hat)^2 ){break}
SE = sigma_hat / sqrt(K){p_end}

{pstd}
The factor sqrt(1 + Kr/T1) accounts for the shared post-treatment component
across folds; it is necessary because the tau_hat_k are not independent.{p_end}

{pstd}
{hi:T-statistic} (CWZ 2026, eq. 2.6):{p_end}

{p 8 8 2}
T_K = tau_hat / SE{p_end}

{pstd}
Under H0: tau = 0, T_K converges to a t-distribution with K-1 degrees
of freedom.{p_end}

{pstd}
{hi:Confidence interval} (CWZ 2026, eq. 2.7):{p_end}

{p 8 8 2}
CI = [ tau_hat - t_(K-1)(1-alpha/2) * SE,  tau_hat + t_(K-1)(1-alpha/2) * SE ]{p_end}

{pstd}
where t_(K-1)(1-alpha/2) is the (1-alpha/2) quantile of the Student
t-distribution with K-1 degrees of freedom. With K = 2 folds, the critical
value is large (t_1(0.95) = 6.31); with K = 5, it is moderate
(t_4(0.95) = 2.13).{p_end}

{dlgtab:Implementation notes}

{pstd}
The SC solver uses a Frank-Wolfe algorithm with active-set inner steps
(Wolfe 1970; Clarkson 2010). Convergence criterion: Frank-Wolfe duality
gap < 1e-10. Maximum iterations: 1000. Weight feasibility: sum w = 1
(tolerance 1e-8), w >= 0 (tolerance -1e-8).{p_end}

{pstd}
The constrained lasso is solved by reformulating the L1-constrained problem
into a simplex-constrained problem on doubled variables (positive and negative
parts of centered slopes), then applying the SC solver. Duality gap criterion:
< 1e-6.{p_end}

{pstd}
For DID conformal CI, p-values at all grid points are computed simultaneously
via matrix operations (vectorized algorithm). For SC and CLASSO CI, each grid
point requires a separate constrained optimization.{p_end}

{pstd}
{it:Computational optimization.}
The moving-block permutation statistic S_s = sum(|u_{circ}[s..s+T1-1]|) for
s = 1,...,T is computed using a cumulative-sum sliding window.  Let
a = |u_{circ}| and C = quadrunningsum(a); then S_s = C[s+T1-1] - C[s-1].
This reduces the per-statistic cost from O(T*T1) to O(T) while producing
numerically identical results.  The quad-precision running sum
({cmd:quadrunningsum()}) ensures no loss of accuracy for large T.
{p_end}

{title:References}

{pstd}
Chernozhukov, V., K. W{"u}thrich, and Y. Zhu. 2018. Exact and
robust conformal inference methods for predictive machine learning with
dependent data. {it:Proceedings of Machine Learning Research} (COLT) 75:
732-749.{p_end}

{pstd}
Chernozhukov, V., K. W{"u}thrich, and Y. Zhu. 2021. An exact and
robust conformal inference method for counterfactual and synthetic
controls. {it:Journal of the American Statistical Association} 116(536):
1849-1864.{p_end}

{pstd}
Chernozhukov, V., K. W{"u}thrich, and Y. Zhu. 2026. Debiasing and
t-tests for synthetic control inference on average causal effects.
{it:Journal of Political Economy}, published online 2 June 2026,
article 742424. doi:10.1086/742424.{p_end}

{pstd}
{hi:Abbreviations used in this file:}{break}
CWZ (2021) = Chernozhukov, W{"u}thrich, and Zhu (2021), JASA.{break}
CWZ (2018) = Chernozhukov, W{"u}thrich, and Zhu (2018), COLT.{break}
CWZ (2026) = Chernozhukov, W{"u}thrich, and Zhu (2026), JPE.{p_end}

{title:Also see}

{psee}
{cmd:help synth} (if installed), {cmd:help regress}, {cmd:help ttest}{p_end}

{psee}
{cmd:help scinference_predict}, {cmd:help scinference_estat}{p_end}

{marker predict}{...}
{title:Post-estimation: scinference_predict}

{p 8 17 2}
{cmd:scinference_predict} {it:newvar} [{cmd:,} {cmd:counterfactual} {cmd:residuals} {cmd:effect}]

{pstd}
{cmd:scinference_predict} generates predicted values from the most recent
{cmd:scinference} estimation. It must be called immediately after {cmd:scinference}
without changing the dataset. The command stores the counterfactual prediction,
residuals, or treatment effect in a new variable.

{pstd}
Mathematical definitions (arXiv-1712.09089v10):

{phang2}
SC: P{c o_hat}_t^N = {it:sum}_j w_j Y_jt{space 4}(w >= 0, {it:sum} w = 1){p_end}

{phang2}
DID: P{c o_hat}_t^N = {it:mu}{c o_hat} + (1/J) {it:sum}_j Y_jt{p_end}

{phang2}
CLasso: P{c o_hat}_t^N = {it:mu}{c o_hat} + {it:sum}_j b_j Y_jt{space 4}(||b||_1 <= 1){p_end}

{dlgtab:Options}

{phang}
{cmd:counterfactual} (default) generates the estimated counterfactual
P{c o_hat}_t^N for all T = T0 + T1 periods in the estimation sample.
Outside the estimation sample, the variable is set to missing.{p_end}

{phang}
{cmd:residuals} generates u{c o_hat}_t = Y_1t - P{c o_hat}_t^N for all T periods
in the estimation sample. For a well-fitting model, pre-treatment residuals
should be small.{p_end}

{phang}
{cmd:effect} generates the estimated treatment effect
theta{c o_hat}_t = Y_1t - P{c o_hat}_t^N for post-treatment periods only
(t > T0). Pre-treatment periods are set to missing.{p_end}

{dlgtab:Stored results}

{pstd}
{cmd:scinference_predict} stores no {cmd:r()} results. It creates the
requested variable in the dataset.{p_end}

{dlgtab:Examples}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(sc)}{p_end}
{phang2}{cmd:. scinference_predict cf_hat}{p_end}
{phang2}{cmd:. scinference_predict resid, residuals}{p_end}
{phang2}{cmd:. scinference_predict effect, effect}{p_end}
{phang2}{cmd:. tsline y1 cf_hat, title("Actual vs. Counterfactual")}{p_end}

{marker estat}{...}
{title:Post-estimation: scinference_estat}

{p 8 17 2}
{cmd:scinference_estat} {it:subcmd}

{pstd}
{cmd:scinference_estat} displays diagnostic statistics from the most recent
{cmd:scinference} estimation. Available subcommands:

{synoptset 20 tabbed}{...}
{synopt:{cmd:residuals}}display residual statistics (pre/post means, SD, max |u|, RMSPE){p_end}
{synopt:{cmd:rmspe}}display pre/post RMSPE and their ratio{p_end}
{synopt:{cmd:weights}}display estimation weights (SC and CLasso only){p_end}
{synopt:{cmd:folds}}display fold-specific treatment effects (t-test only){p_end}
{synoptend}{...}

{dlgtab:residuals}

{pstd}
Displays pre- and post-treatment residual statistics:

{phang2}pre_mean = (1/T0) {it:sum}_{t=1}^{T0} u_t{p_end}
{phang2}pre_sd = sqrt(1/(T0-1) {it:sum}(u_t - u_bar)^2){p_end}
{phang2}pre_max_abs = max|u_t| for t <= T0{p_end}
{phang2}post_mean, post_sd, post_max_abs defined analogously{p_end}

{pstd}
Returns: {cmd:r(pre_mean)}, {cmd:r(pre_sd)}, {cmd:r(pre_max_abs)},
{cmd:r(pre_rmspe)}, {cmd:r(post_mean)}, {cmd:r(post_sd)},
{cmd:r(post_max_abs)}, {cmd:r(post_rmspe)}{p_end}

{dlgtab:rmspe}

{pstd}
Displays the root mean squared prediction error:

{phang2}pre_rmspe = sqrt(1/T0 * {it:sum}_{t=1}^{T0} u_t^2){p_end}
{phang2}post_rmspe = sqrt(1/T1 * {it:sum}_{t=T0+1}^{T} u_t^2){p_end}
{phang2}ratio = post_rmspe / pre_rmspe{p_end}

{pstd}
The ratio is a standard measure for placebo tests: if the post-treatment
RMSPE is much larger than the pre-treatment RMSPE, the treatment effect
is large relative to pre-treatment fit.{p_end}

{pstd}
Returns: {cmd:r(pre_rmspe)}, {cmd:r(post_rmspe)}, {cmd:r(ratio)}{p_end}

{dlgtab:weights}

{pstd}
Displays the estimated weights for SC and CLasso. Only available after
{cmd:estimation(sc)} or {cmd:estimation(classo)}. DID uses equal weights
by construction.

{pstd}
For SC: displays all nonzero weights w_j > 0, verifies sum w = 1.{p_end}

{pstd}
For CLasso: displays all nonzero slopes b_j, reports ||b||_1 norm and
intercept.{p_end}

{pstd}
Returns: {cmd:r(n_controls)}, {cmd:r(n_nonzero)},
{cmd:r(weight_sum)} (SC) or {cmd:r(l1_norm)} (CLasso),
{cmd:r(weights)} (1 x J matrix){p_end}

{dlgtab:folds}

{pstd}
Displays fold-specific treatment effect estimates for the cross-fit t-test.
Only available after {cmd:inference(ttest)}.

{pstd}
For each fold k = 1,...,K, displays tau_hat_k. Then reports:

{phang2}ATT = (1/K) {it:sum}_k tau_hat_k{p_end}
{phang2}SE = sqrt(1 + Kr/T1) * sqrt(1/(K-1) {it:sum}(tau_hat_k - tau_hat)^2) / sqrt(K){p_end}

{pstd}
Source: CWZ (2026), Section 2.{p_end}

{pstd}
Returns: {cmd:r(att)}, {cmd:r(se)}, {cmd:r(K)}, {cmd:r(fold_size)},
{cmd:r(tau_vec)} (1 x K matrix){p_end}

{dlgtab:Examples}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) estimation(sc)}{p_end}
{phang2}{cmd:. scinference_estat residuals}{p_end}
{phang2}{cmd:. scinference_estat rmspe}{p_end}
{phang2}{cmd:. scinference_estat weights}{p_end}

{phang2}{cmd:. scinference y1 y0a y0b y0c, t0(18) t1(6) inference(ttest) estimation(sc) k(3)}{p_end}
{phang2}{cmd:. scinference_estat folds}{p_end}
{phang2}{cmd:. scinference_estat rmspe}{p_end}
