*! version 0.1.0  29jun2026
program define scinference, rclass
    version 16.0

    // Version query: scinference, version
    local __scinference_ver_check = lower(strtrim(`"`0'"'))
    if (`"`__scinference_ver_check'"' == ", version" | `"`__scinference_ver_check'"' == ",version") {
        display as text "scinference version 0.1.0  (29jun2026)"
        display as text "Methodology: Chernozhukov, Wuthrich, Zhu"
        display as text "Stata implementation: Xuanyu Cai, Wenli Xu"
        display as text "Reference: CWZ (2021, JASA; 2018, COLT; 2026, JPE)"
        exit
    }

    local __scinference_raw_lc = lower(`"`0'"')
    foreach __scinference_ws in 9 10 13 {
        local __scinference_char = char(`__scinference_ws')
        local __scinference_raw_lc : subinstr local __scinference_raw_lc "`__scinference_char'" " ", all
    }
    local __scinference_raw_lc = " `__scinference_raw_lc'"
    forvalues __scinference_i = 1/20 {
        local __scinference_raw_lc : subinstr local __scinference_raw_lc "  " " ", all
    }
    local __sc_exp_inference = strpos("`__scinference_raw_lc'", " inference(") | strpos("`__scinference_raw_lc'", " inference (")
    local __sc_exp_estimation = strpos("`__scinference_raw_lc'", " estimation(") | strpos("`__scinference_raw_lc'", " estimation (")
    local __sc_exp_k = strpos("`__scinference_raw_lc'", " k(") | strpos("`__scinference_raw_lc'", " k (")
    local __sc_exp_nperm = strpos("`__scinference_raw_lc'", " nperm(") | strpos("`__scinference_raw_lc'", " nperm (")
    local __sc_exp_alpha = strpos("`__scinference_raw_lc'", " alp(") | strpos("`__scinference_raw_lc'", " alp (") | strpos("`__scinference_raw_lc'", " alph(") | strpos("`__scinference_raw_lc'", " alph (") | strpos("`__scinference_raw_lc'", " alpha(") | strpos("`__scinference_raw_lc'", " alpha (")
    local __sc_exp_theta0 = strpos("`__scinference_raw_lc'", " theta0(") | strpos("`__scinference_raw_lc'", " theta0 (")
    local __sc_exp_perm = strpos("`__scinference_raw_lc'", " permutation(") | strpos("`__scinference_raw_lc'", " permutation (")
    local __sc_exp_cigrid = strpos("`__scinference_raw_lc'", " cigrid(") | strpos("`__scinference_raw_lc'", " cigrid (")
    local __sc_exp_lseit = strpos("`__scinference_raw_lc'", " lseit(") | strpos("`__scinference_raw_lc'", " lseit (") | strpos("`__scinference_raw_lc'", " lseity(") | strpos("`__scinference_raw_lc'", " lseity (") | strpos("`__scinference_raw_lc'", " lseityp(") | strpos("`__scinference_raw_lc'", " lseityp (") | strpos("`__scinference_raw_lc'", " lseitype(") | strpos("`__scinference_raw_lc'", " lseitype (")
    if (regexm("`__scinference_raw_lc'", " cigrid *\( *\. *\)") | regexm("`__scinference_raw_lc'", " cigrid *\( *\.[a-z] *\)") | regexm("`__scinference_raw_lc'", " cigrid *\([^)]* \.[a-z]")) {
        di as err "cigrid() must contain finite numeric values"
        exit 198
    }
    if (regexm("`__scinference_raw_lc'", " theta0 *\( *\. *\)") | regexm("`__scinference_raw_lc'", " theta0 *\( *\.[a-z] *\)") | regexm("`__scinference_raw_lc'", " theta0 *\([^)]* \.[a-z]")) {
        di as err "theta0() must contain finite numeric values"
        exit 198
    }

    syntax varlist(min=2 numeric) [if] [in], ///
        T0(integer) T1(integer) ///
        [ INFERence(string) ALPha(real 0.1) CI ///
          THETA0(numlist) ESTimation(string) PERMutation(string) ///
          CIGRid(numlist) NPERM(integer 5000) LSEIType(integer 1) K(integer 2) ///
          QUIetly ]

    if (`t0' <= 0) {
        di as err "t0() must be positive"
        exit 198
    }
    if (`t1' <= 0) {
        di as err "t1() must be positive"
        exit 198
    }
    if (`alpha' <= 0 | `alpha' >= 1) {
        di as err "alpha() must be between 0 and 1"
        exit 198
    }
    if (`nperm' <= 0) {
        di as err "nperm() must be positive"
        exit 198
    }

    local inference = lower("`inference'")
    if (`__sc_exp_inference' & "`inference'" == "") {
        di as err "inference() must be conformal or ttest"
        exit 198
    }
    if ("`inference'" == "") local inference "conformal"
    if !inlist("`inference'", "conformal", "ttest") {
        di as err "inference() must be conformal or ttest"
        exit 198
    }

    local estimation = lower("`estimation'")
    if (`__sc_exp_estimation' & "`estimation'" == "") {
        di as err "estimation() must be did, sc, or classo for conformal inference"
        exit 198
    }
    if ("`estimation'" == "") local estimation "sc"
    if ("`inference'" == "conformal" & !inlist("`estimation'", "did", "sc", "classo")) {
        di as err "estimation() must be did, sc, or classo for conformal inference"
        exit 198
    }
    if ("`inference'" == "ttest" & !inlist("`estimation'", "did", "sc")) {
        di as err "estimation() must be did or sc for t-test inference"
        exit 198
    }
    if ("`inference'" == "conformal" & `__sc_exp_k') {
        di as err "k() is only allowed for t-test inference"
        exit 198
    }
    if ("`inference'" == "ttest" & `k' <= 1) {
        di as err "k() must be strictly greater than 1"
        exit 198
    }
    if ("`inference'" == "ttest" & `k' > `t0') {
        di as err "k() must not exceed t0()"
        exit 198
    }

    local permutation = lower("`permutation'")
    if (`__sc_exp_perm' & "`permutation'" == "") {
        di as err "permutation() must be mb or iid"
        exit 198
    }
    if ("`permutation'" == "") local permutation "mb"
    if ("`inference'" == "conformal" & !inlist("`permutation'", "mb", "iid")) {
        di as err "permutation() must be mb or iid"
        exit 198
    }
    if ("`inference'" == "ttest" & `__sc_exp_perm') {
        di as err "permutation() is only allowed for conformal inference"
        exit 198
    }
    if (`__sc_exp_lseit' & ("`estimation'" != "sc" | `lseitype' != 1)) {
        di as err "lseitype() is only supported as lseitype(1) with estimation(sc)"
        exit 198
    }
    if (("`inference'" != "conformal" | "`permutation'" != "iid") & `__sc_exp_nperm') {
        di as err "nperm() is only allowed with permutation(iid)"
        di as err "  (moving-block permutation is deterministic and enumerates all T circular shifts)"
        exit 198
    }
    if ("`inference'" == "ttest" & "`cigrid'" != "") {
        di as err "cigrid() is only allowed with conformal ci"
        exit 198
    }
    if ("`inference'" == "conformal" & "`ci'" == "" & `__sc_exp_cigrid') {
        di as err "cigrid() is only allowed with conformal ci"
        exit 198
    }
    if (`__sc_exp_cigrid') {
        foreach __sc_grid_value of local cigrid {
            if ("`__sc_grid_value'" == "." | regexm("`__sc_grid_value'", "^\.[a-z]$")) {
                di as err "cigrid() must contain finite numeric values"
                exit 198
            }
        }
    }
    if ("`inference'" == "conformal" & "`ci'" != "" & "`cigrid'" == "") {
        di as err "cigrid() is required when ci is specified for conformal inference"
        exit 198
    }

    marksample touse, novarlist
    quietly count if `touse'
    if (r(N) != `t0' + `t1') {
        di as err "t0() + t1() = `=`t0'+`t1'' but sample has `=r(N)' observations; they must be equal"
        exit 198
    }

    unab fullvarlist : `varlist'
    gettoken treated controls : fullvarlist
    local ncontrols : word count `controls'
    if (`ncontrols' < 1) {
        di as err "varlist must contain one treated variable and at least one control variable"
        exit 198
    }
    markout `touse' `fullvarlist'
    quietly count if `touse'
    if (r(N) != `t0' + `t1') {
        di as err "marked sample must contain no missing values in treated or control variables"
        exit 198
    }

    if (`__sc_exp_theta0' & "`theta0'" == "") {
        di as err "theta0() must be a scalar or have length t1()"
        exit 198
    }
    if ("`theta0'" == "") local theta0 "0"
    if (`__sc_exp_theta0') {
        foreach __sc_theta_value of local theta0 {
            if ("`__sc_theta_value'" == "." | regexm("`__sc_theta_value'", "^\.[a-z]$")) {
                di as err "theta0() must contain finite numeric values"
                exit 198
            }
        }
    }
    local ntheta : word count `theta0'
    if (`ntheta' != 1 & `ntheta' != `t1') {
        di as err "theta0() must be a scalar or have length t1()"
        exit 198
    }
    if ("`inference'" == "ttest" & `__sc_exp_theta0') {
        di as err "theta0() is only allowed for conformal inference"
        exit 198
    }
    if ("`inference'" == "conformal" & "`ci'" == "" & `__sc_exp_alpha') {
        di as err "alpha() is only allowed with conformal ci or t-test inference"
        exit 198
    }

    return scalar alpha = `alpha'
    return scalar T0 = `t0'
    return scalar T1 = `t1'
    return scalar J = `ncontrols'
    return scalar K = `k'
    return scalar n_perm = `nperm'
    local __scinference_handled 0
    local __sc_solver_max_iter_limit 1000
    local __sc_solver_weight_tol 1e-8
    local __sc_solver_gap_tol 1e-6

    if ("`inference'" == "conformal" & inlist("`estimation'", "did", "sc", "classo") & inlist("`permutation'", "mb", "iid")) {
        if ("`ci'" != "" & !inlist("`estimation'", "did", "sc", "classo")) {
            di as err "ci is currently implemented for estimation(did), estimation(sc), and estimation(classo)"
            exit 498
        }
        quietly {
            tempvar sample_order y1null y0mean resid absresid
            gen long `sample_order' = sum(`touse')
            gen double `y1null' = `treated' if `touse'
            local theta_list "`theta0'"
            local theta_count : word count `theta_list'
            if (`theta_count' == 1) {
                replace `y1null' = `treated' - real("`theta_list'") ///
                    if `touse' & `sample_order' > `t0'
            }
            else {
                forvalues i = 1/`t1' {
                    local theta_i : word `i' of `theta_list'
                    replace `y1null' = `treated' - real("`theta_i'") ///
                        if `touse' & `sample_order' == `=`t0' + `i''
                }
            }

            if ("`estimation'" == "did") {
                gen double `resid' = . if `touse'
                mata: _scinference_did_residuals("`y1null'", "`controls'", "`touse'", "`resid'")

                summarize `resid' if `touse', meanonly
                return scalar did_resid_sum = r(sum)
                return scalar did_resid_mean = r(mean)
                gen double `absresid' = abs(`resid') if `touse'
                summarize `absresid' if `touse', meanonly
                return scalar did_resid_max_abs = r(max)

                // Save DID weights (equal) for post-estimation
                mata: st_matrix("__scinference_weights", J(1, `ncontrols', 1/`ncontrols'))
            }
            else if ("`estimation'" == "sc") {
                gen double `resid' = . if `touse'
                scalar __sc_sc_maxiter = 0
                scalar __sc_sc_maxdelta = 0
                mata: _scinference_sc_residuals("`y1null'", "`controls'", "`touse'", "`resid'")
                summarize `resid' if `touse', meanonly
                return scalar sc_resid_sum = r(sum)
                return scalar sc_resid_mean = r(mean)
                gen double `absresid' = abs(`resid') if `touse'
                summarize `absresid' if `touse', meanonly
                return scalar sc_resid_max_abs = r(max)
                return scalar sc_solver_max_iter = scalar(__sc_sc_maxiter)
                return scalar sc_solver_max_delta = scalar(__sc_sc_maxdelta)
                return scalar sc_weight_sum = scalar(__sc_sc_wsum)
                return scalar sc_weight_min = scalar(__sc_sc_wmin)
                return scalar sc_objective = scalar(__sc_sc_objective)
            }
            else {
                gen double `resid' = . if `touse'
                scalar __sc_classo_maxiter = 0
                scalar __sc_classo_maxdelta = 0
                mata: _scinference_classo_residuals("`y1null'", "`controls'", "`touse'", "`resid'")
                summarize `resid' if `touse', meanonly
                return scalar classo_resid_sum = r(sum)
                return scalar classo_resid_mean = r(mean)
                gen double `absresid' = abs(`resid') if `touse'
                summarize `absresid' if `touse', meanonly
                return scalar classo_resid_max_abs = r(max)
                return scalar classo_solver_max_iter = scalar(__sc_classo_maxiter)
                return scalar classo_solver_max_delta = scalar(__sc_classo_maxdelta)
                return scalar classo_intercept = scalar(__sc_classo_intercept)
                return scalar classo_slope_l1 = scalar(__sc_classo_l1)
                return scalar classo_slope_max_abs = scalar(__sc_classo_slope_max_abs)
                return scalar classo_objective = scalar(__sc_classo_objective)
                return scalar classo_objective_gap = scalar(__sc_classo_objective_gap)
            }
        }
        if ("`estimation'" == "sc") {
            if (missing(scalar(__sc_sc_objective)) | missing(scalar(__sc_sc_wsum)) | ///
                missing(scalar(__sc_sc_wmin)) | missing(scalar(__sc_sc_maxiter)) | ///
                scalar(__sc_sc_maxiter) >= `__sc_solver_max_iter_limit' | ///
                abs(scalar(__sc_sc_wsum) - 1) > `__sc_solver_weight_tol' | ///
                scalar(__sc_sc_wmin) < -`__sc_solver_weight_tol') {
                di as err "synthetic-control solver failed to converge."
                if (!missing(scalar(__sc_sc_maxiter))) {
                    di as err "  Iterations: " as res scalar(__sc_sc_maxiter) as err " (limit: `__sc_solver_max_iter_limit')"
                }
                if (!missing(scalar(__sc_sc_maxdelta))) {
                    di as txt "  Max weight change: " as res %12.2e scalar(__sc_sc_maxdelta)
                }
                if (!missing(scalar(__sc_sc_wsum))) {
                    di as txt "  Weight sum: " as res %12.8f scalar(__sc_sc_wsum) as txt " (expected: 1.0)"
                }
                if (!missing(scalar(__sc_sc_wmin))) {
                    di as txt "  Min weight: " as res %12.2e scalar(__sc_sc_wmin) as txt " (expected: >= 0)"
                }
                di as txt "Suggestions: (1) Check for collinearity among control variables."
                di as txt "             (2) Reduce number of controls or increase t0()."
                di as txt "             (3) Verify that control series are not constant or near-identical."
                capture scalar drop __scinference_resid_mean
                capture scalar drop __sc_sc_maxiter __sc_sc_maxdelta __sc_sc_wsum ///
                    __sc_sc_wmin __sc_sc_objective
                exit 498
            }
        }
        if ("`estimation'" == "classo") {
            if (missing(scalar(__sc_classo_objective)) | missing(scalar(__sc_classo_objective_gap)) | ///
                missing(scalar(__sc_classo_l1)) | missing(scalar(__sc_classo_slope_max_abs)) | ///
                missing(scalar(__sc_classo_maxiter)) | ///
                scalar(__sc_classo_maxiter) >= `__sc_solver_max_iter_limit' | ///
                scalar(__sc_classo_l1) > 1 + `__sc_solver_weight_tol' | ///
                scalar(__sc_classo_objective_gap) > `__sc_solver_gap_tol') {
                di as err "constrained-lasso solver failed to converge."
                if (!missing(scalar(__sc_classo_maxiter))) {
                    di as err "  Iterations: " as res scalar(__sc_classo_maxiter) as err " (limit: `__sc_solver_max_iter_limit')"
                }
                if (!missing(scalar(__sc_classo_l1))) {
                    di as txt "  L1 norm of slopes: " as res %12.8f scalar(__sc_classo_l1) as txt " (constraint: <= 1.0)"
                }
                if (!missing(scalar(__sc_classo_objective_gap))) {
                    di as txt "  Duality gap: " as res %12.2e scalar(__sc_classo_objective_gap) as txt " (tolerance: `__sc_solver_gap_tol')"
                }
                di as txt "Suggestions: (1) Check for collinearity among control variables."
                di as txt "             (2) Reduce number of controls or increase t0()."
                di as txt "             (3) Verify that control series are not constant."
                capture scalar drop __scinference_resid_mean
                capture scalar drop __sc_classo_maxiter __sc_classo_maxdelta ///
                    __sc_classo_intercept __sc_classo_l1 __sc_classo_slope_max_abs ///
                    __sc_classo_objective __sc_classo_objective_gap
                exit 498
            }
        }

        if ("`permutation'" == "mb") {
            mata: _scinference_block_pvalue("`resid'", "`touse'", `t0', `t1')
        }
        else {
            if ("`quietly'" == "" & `nperm' > 10000) {
                di as txt "Computing IID permutation p-value (" as res `nperm' as txt " draws)..."
            }
            local __show_progress = ("`quietly'" == "" & `nperm' > 10000)
            mata: _scinference_iid_pvalue("`resid'", "`touse'", `t0', `t1', `nperm', `__show_progress')
        }
        return scalar p_val = scalar(__scinference_p_val)
        return scalar observed_stat = scalar(__scinference_observed_stat)
        if ("`permutation'" == "mb") {
            return scalar block_stat_min = scalar(__scinference_stat_min)
            return scalar block_stat_max = scalar(__scinference_stat_max)
        }
        else {
            return scalar iid_stat_min = scalar(__scinference_stat_min)
            return scalar iid_stat_max = scalar(__scinference_stat_max)
            return scalar iid_extreme_count = scalar(__scinference_iid_extreme_count)
        }
        scalar __scinference_display_p_val = scalar(__scinference_p_val)

        if ("`ci'" != "" & "`estimation'" == "did") {
            local __sc_ngrid : word count `cigrid'
            if ("`quietly'" == "" & `__sc_ngrid' > 100) {
                di as txt "Computing DID confidence intervals (" as res `__sc_ngrid' as txt " grid points x " as res `t1' as txt " periods)..."
            }
            mata: _scinference_did_ci("`treated'", "`controls'", "`touse'", `t0', `t1', `alpha', "`cigrid'")
            // Warn if any CI period is empty
            if ("`quietly'" == "") {
                tempname __lb_check __ub_check
                matrix `__lb_check' = __scinference_lb
                matrix `__ub_check' = __scinference_ub
                forvalues __ci_t = 1/`t1' {
                    if (`__lb_check'[1, `__ci_t'] == . | `__ub_check'[1, `__ci_t'] == .) {
                        display as text "  {it:note: confidence interval is empty at period `__ci_t'; consider widening cigrid()}"
                    }
                }
            }
            return matrix lb = __scinference_lb
            return matrix ub = __scinference_ub
            return scalar ci_grid_n = scalar(__scinference_ci_grid_n)
            return scalar ci_p_min = scalar(__scinference_ci_p_min)
            return scalar ci_p_max = scalar(__scinference_ci_p_max)
            capture matrix drop __scinference_lb __scinference_ub
            capture scalar drop __scinference_ci_grid_n __scinference_ci_p_min __scinference_ci_p_max
        }
        if ("`ci'" != "" & "`estimation'" == "sc") {
            local __sc_ngrid : word count `cigrid'
            if ("`quietly'" == "" & `__sc_ngrid' > 100) {
                di as txt "Computing SC confidence intervals (" as res `__sc_ngrid' as txt " grid points x " as res `t1' as txt " periods)..."
                di as txt "  (each grid point requires solving a constrained optimization)"
            }
            mata: _scinference_sc_ci("`treated'", "`controls'", "`touse'", `t0', `t1', `alpha', "`cigrid'")
            if (missing(scalar(__sc_sc_ci_objective_min)) | missing(scalar(__sc_sc_ci_objective_max)) | ///
                missing(scalar(__sc_sc_ci_wsum_min)) | missing(scalar(__sc_sc_ci_wsum_max)) | ///
                missing(scalar(__sc_sc_ci_wmin)) | missing(scalar(__sc_sc_ci_maxiter)) | ///
                scalar(__sc_sc_ci_maxiter) >= `__sc_solver_max_iter_limit' | ///
                abs(scalar(__sc_sc_ci_wsum_min) - 1) > `__sc_solver_weight_tol' | ///
                abs(scalar(__sc_sc_ci_wsum_max) - 1) > `__sc_solver_weight_tol' | ///
                scalar(__sc_sc_ci_wmin) < -`__sc_solver_weight_tol') {
                di as err "synthetic-control CI solver failed to converge."
                di as txt "  CI solver max iterations: " as res scalar(__sc_sc_ci_maxiter)
                if (!missing(scalar(__sc_sc_ci_wsum_min))) {
                    di as txt "  Weight sum range: [" as res %9.6f scalar(__sc_sc_ci_wsum_min) as txt ", " as res %9.6f scalar(__sc_sc_ci_wsum_max) as txt "]"
                }
                di as txt "Suggestions: Use a coarser cigrid() or reduce the number of controls."
                capture matrix drop __scinference_lb __scinference_ub
                capture scalar drop __scinference_ci_grid_n __scinference_ci_p_min __scinference_ci_p_max
                capture scalar drop __sc_sc_ci_maxiter __sc_sc_ci_maxdelta ///
                    __sc_sc_ci_wsum_min __sc_sc_ci_wsum_max __sc_sc_ci_wmin ///
                    __sc_sc_ci_objective_min __sc_sc_ci_objective_max
                exit 498
            }
            // Warn if any CI period is empty
            if ("`quietly'" == "") {
                tempname __lb_check __ub_check
                matrix `__lb_check' = __scinference_lb
                matrix `__ub_check' = __scinference_ub
                forvalues __ci_t = 1/`t1' {
                    if (`__lb_check'[1, `__ci_t'] == . | `__ub_check'[1, `__ci_t'] == .) {
                        display as text "  {it:note: confidence interval is empty at period `__ci_t'; consider widening cigrid()}"
                    }
                }
            }
            return matrix lb = __scinference_lb
            return matrix ub = __scinference_ub
            return scalar ci_grid_n = scalar(__scinference_ci_grid_n)
            return scalar ci_p_min = scalar(__scinference_ci_p_min)
            return scalar ci_p_max = scalar(__scinference_ci_p_max)
            return scalar sc_ci_solver_max_iter = scalar(__sc_sc_ci_maxiter)
            return scalar sc_ci_solver_max_delta = scalar(__sc_sc_ci_maxdelta)
            return scalar sc_ci_weight_sum_min = scalar(__sc_sc_ci_wsum_min)
            return scalar sc_ci_weight_sum_max = scalar(__sc_sc_ci_wsum_max)
            return scalar sc_ci_weight_min = scalar(__sc_sc_ci_wmin)
            return scalar sc_ci_objective_min = scalar(__sc_sc_ci_objective_min)
            return scalar sc_ci_objective_max = scalar(__sc_sc_ci_objective_max)
            capture matrix drop __scinference_lb __scinference_ub
            capture scalar drop __scinference_ci_grid_n __scinference_ci_p_min __scinference_ci_p_max
            capture scalar drop __sc_sc_ci_maxiter __sc_sc_ci_maxdelta ///
                __sc_sc_ci_wsum_min __sc_sc_ci_wsum_max __sc_sc_ci_wmin ///
                __sc_sc_ci_objective_min __sc_sc_ci_objective_max
        }
        if ("`ci'" != "" & "`estimation'" == "classo") {
            local __sc_ngrid : word count `cigrid'
            if ("`quietly'" == "" & `__sc_ngrid' > 100) {
                di as txt "Computing CLASSO confidence intervals (" as res `__sc_ngrid' as txt " grid points x " as res `t1' as txt " periods)..."
                di as txt "  (each grid point requires solving a constrained optimization)"
            }
            mata: _scinference_classo_ci("`treated'", "`controls'", "`touse'", `t0', `t1', `alpha', "`cigrid'")
            if (missing(scalar(__sc_classo_ci_objective_min)) | missing(scalar(__sc_classo_ci_objective_max)) | ///
                missing(scalar(__sc_classo_ci_objective_gap_max)) | ///
                missing(scalar(__sc_classo_ci_l1_min)) | missing(scalar(__sc_classo_ci_l1_max)) | ///
                missing(scalar(__sc_classo_ci_maxiter)) | ///
                scalar(__sc_classo_ci_maxiter) >= `__sc_solver_max_iter_limit' | ///
                scalar(__sc_classo_ci_l1_max) > 1 + `__sc_solver_weight_tol' | ///
                scalar(__sc_classo_ci_objective_gap_max) > `__sc_solver_gap_tol') {
                di as err "constrained-lasso CI solver failed to converge."
                di as txt "  CI solver max iterations: " as res scalar(__sc_classo_ci_maxiter)
                if (!missing(scalar(__sc_classo_ci_objective_gap_max))) {
                    di as txt "  Max duality gap: " as res %12.2e scalar(__sc_classo_ci_objective_gap_max)
                }
                di as txt "Suggestions: Use a coarser cigrid() or reduce the number of controls."
                capture matrix drop __scinference_lb __scinference_ub
                capture scalar drop __scinference_ci_grid_n __scinference_ci_p_min __scinference_ci_p_max
                capture scalar drop __sc_classo_ci_maxiter __sc_classo_ci_maxdelta ///
                    __sc_classo_ci_l1_min __sc_classo_ci_l1_max __sc_classo_ci_slope_max_abs ///
                    __sc_classo_ci_objective_min __sc_classo_ci_objective_max ///
                    __sc_classo_ci_objective_gap_max __sc_classo_ci_intercept_min ///
                    __sc_classo_ci_intercept_max
                exit 498
            }
            // Warn if any CI period is empty
            if ("`quietly'" == "") {
                tempname __lb_check __ub_check
                matrix `__lb_check' = __scinference_lb
                matrix `__ub_check' = __scinference_ub
                forvalues __ci_t = 1/`t1' {
                    if (`__lb_check'[1, `__ci_t'] == . | `__ub_check'[1, `__ci_t'] == .) {
                        display as text "  {it:note: confidence interval is empty at period `__ci_t'; consider widening cigrid()}"
                    }
                }
            }
            return matrix lb = __scinference_lb
            return matrix ub = __scinference_ub
            return scalar ci_grid_n = scalar(__scinference_ci_grid_n)
            return scalar ci_p_min = scalar(__scinference_ci_p_min)
            return scalar ci_p_max = scalar(__scinference_ci_p_max)
            return scalar classo_ci_solver_max_iter = scalar(__sc_classo_ci_maxiter)
            return scalar classo_ci_solver_max_delta = scalar(__sc_classo_ci_maxdelta)
            return scalar classo_ci_slope_l1_min = scalar(__sc_classo_ci_l1_min)
            return scalar classo_ci_slope_l1_max = scalar(__sc_classo_ci_l1_max)
            return scalar classo_ci_slope_max_abs = scalar(__sc_classo_ci_slope_max_abs)
            return scalar classo_ci_objective_min = scalar(__sc_classo_ci_objective_min)
            return scalar classo_ci_objective_max = scalar(__sc_classo_ci_objective_max)
            return scalar classo_ci_objective_gap_max = scalar(__sc_classo_ci_objective_gap_max)
            return scalar classo_ci_intercept_min = scalar(__sc_classo_ci_intercept_min)
            return scalar classo_ci_intercept_max = scalar(__sc_classo_ci_intercept_max)
            capture matrix drop __scinference_lb __scinference_ub
            capture scalar drop __scinference_ci_grid_n __scinference_ci_p_min __scinference_ci_p_max
            capture scalar drop __sc_classo_ci_maxiter __sc_classo_ci_maxdelta ///
                __sc_classo_ci_l1_min __sc_classo_ci_l1_max __sc_classo_ci_slope_max_abs ///
                __sc_classo_ci_objective_min __sc_classo_ci_objective_max ///
                __sc_classo_ci_objective_gap_max __sc_classo_ci_intercept_min ///
                __sc_classo_ci_intercept_max
        }

        // Save state for post-estimation commands
        if ("`estimation'" == "did") {
            local __scinf_intercept = scalar(__scinference_resid_mean)
        }
        else if ("`estimation'" == "classo") {
            local __scinf_intercept = scalar(__sc_classo_intercept)
        }
        else {
            local __scinf_intercept = 0
        }
        mata: _scinference_store_state("`estimation'", "`inference'", `t0', `t1', 0, `__scinf_intercept', "`treated'", "`controls'", "`touse'")
        return matrix weights = __scinference_weights
        capture matrix drop __scinference_weights

        capture scalar drop __scinference_resid_mean
        scalar drop __scinference_p_val __scinference_observed_stat ///
            __scinference_stat_min __scinference_stat_max
        capture scalar drop __scinference_iid_extreme_count
        capture scalar drop __sc_sc_maxiter __sc_sc_maxdelta __sc_sc_wsum ///
            __sc_sc_wmin __sc_sc_objective
        capture scalar drop __sc_classo_maxiter __sc_classo_maxdelta ///
            __sc_classo_intercept __sc_classo_l1 __sc_classo_slope_max_abs ///
            __sc_classo_objective __sc_classo_objective_gap
        if ("`estimation'" == "did") local estimation_label "difference-in-differences"
        else if ("`estimation'" == "sc") local estimation_label "synthetic control"
        else local estimation_label "constrained lasso"
        local internal_estimation_label = upper("`estimation'")
        if ("`permutation'" == "mb") local inference_label "conformal, moving-block"
        else local inference_label "conformal, IID"
        if ("`quietly'" == "") {
            di as txt "scinference results"
            di as txt "  Estimator     : `estimation_label'"
            di as txt "  Inference     : `inference_label'"
            di as txt "  Alpha         : " as res %9.4f `alpha'
            di as txt "  P-value       : " as res %9.6f scalar(__scinference_display_p_val)
            if ("`ci'" != "") {
                di as txt "  Pointwise CI  : stored in r(lb) and r(ub)"
            }
        }
        scalar drop __scinference_display_p_val
        local __scinference_handled 1
    }

    if ("`inference'" == "ttest" & inlist("`estimation'", "did", "sc")) {
        quietly mata: _scinference_ttest("`treated'", "`controls'", "`touse'", `t0', `t1', `k', `alpha', "`estimation'")
        if ("`estimation'" == "sc") {
            if (missing(scalar(__sc_sc_maxiter)) | missing(scalar(__sc_sc_maxdelta)) | ///
                missing(scalar(__sc_sc_wsum_min)) | ///
                missing(scalar(__sc_sc_wsum_max)) | missing(scalar(__sc_sc_wmin)) | ///
                scalar(__sc_sc_maxdelta) > `__sc_solver_weight_tol' | ///
                abs(scalar(__sc_sc_wsum_min) - 1) > `__sc_solver_weight_tol' | ///
                abs(scalar(__sc_sc_wsum_max) - 1) > `__sc_solver_weight_tol' | ///
                scalar(__sc_sc_wmin) < -`__sc_solver_weight_tol') {
                di as err "synthetic-control t-test solver failed to converge."
                di as txt "  Max delta: " as res %12.2e scalar(__sc_sc_maxdelta)
                if (!missing(scalar(__sc_sc_wsum_min))) {
                    di as txt "  Weight sum range: [" as res %9.6f scalar(__sc_sc_wsum_min) as txt ", " as res %9.6f scalar(__sc_sc_wsum_max) as txt "]"
                }
                di as txt "Suggestions: Reduce k() or number of controls, or increase t0()."
                capture scalar drop __scinference_att __scinference_se __scinference_lb ///
                    __scinference_ub __scinference_t_hat __scinference_ci_df ///
                    __scinference_fold_size
                capture scalar drop __sc_sc_maxiter __sc_sc_maxdelta __sc_sc_wsum_min ///
                    __sc_sc_wsum_max __sc_sc_wmin
                exit 498
            }
        }
        if (missing(scalar(__scinference_se)) | scalar(__scinference_se) <= 0) {
            di as err "T-test inference requires a positive fold-effect standard error."
            di as txt "  All K=" as res `k' as txt " folds produced identical or degenerate treatment effects."
            di as txt "Suggestions: (1) Increase t0() to allow more variation across folds."
            di as txt "             (2) Reduce k() to increase fold size."
            di as txt "             (3) Check whether treatment effect is constant across pre-treatment."
            scalar drop __scinference_att __scinference_se __scinference_lb ///
                __scinference_ub __scinference_t_hat __scinference_ci_df ///
                __scinference_fold_size
            capture scalar drop __sc_sc_maxiter __sc_sc_maxdelta __sc_sc_wsum_min ///
                __sc_sc_wsum_max __sc_sc_wmin
            exit 498
        }
        return scalar att = scalar(__scinference_att)
        return scalar se = scalar(__scinference_se)
        return scalar lb = scalar(__scinference_lb)
        return scalar ub = scalar(__scinference_ub)
        return scalar t_hat = scalar(__scinference_t_hat)
        return scalar tau_hat = scalar(__scinference_att)
        return scalar se_hat = scalar(__scinference_se)
        return scalar ci_df = scalar(__scinference_ci_df)
        return scalar fold_size = scalar(__scinference_fold_size)
        if ("`estimation'" == "sc") {
            return scalar sc_solver_max_iter = scalar(__sc_sc_maxiter)
            return scalar sc_solver_max_delta = scalar(__sc_sc_maxdelta)
            return scalar sc_weight_sum_min = scalar(__sc_sc_wsum_min)
            return scalar sc_weight_sum_max = scalar(__sc_sc_wsum_max)
            return scalar sc_weight_min = scalar(__sc_sc_wmin)
        }

        if ("`estimation'" == "did") local estimation_label "difference-in-differences"
        else local estimation_label "synthetic control"
        local internal_estimation_label = upper("`estimation'")
        local ci_level_label : display %9.3g (1 - `alpha') * 100
        local ci_level_label = strtrim("`ci_level_label'")

        // Save state for post-estimation commands
        local __scinf_intercept_val = scalar(__scinf_ttest_intercept)
        mata: _scinference_store_state("`estimation'", "`inference'", `t0', `t1', `k', `__scinf_intercept_val', "`treated'", "`controls'", "`touse'")
        capture scalar drop __scinf_ttest_intercept
        return matrix weights = __scinference_weights
        return matrix tau_vec = __scinference_tau_vec
        capture matrix drop __scinference_weights __scinference_tau_vec

        if ("`quietly'" == "") {
            di as txt "scinference results"
            di as txt "  Estimator     : `estimation_label'"
            di as txt "  Inference     : cross-fit t-test"
            di as txt "  Alpha         : " as res %9.4f `alpha'
            di as txt "  ATT           : " as res %9.6f scalar(__scinference_att)
            di as txt "  SE            : " as res %9.6f scalar(__scinference_se)
            di as txt "  `ci_level_label'% CI        : [" as res %9.6f scalar(__scinference_lb) ///
                as txt ", " as res %9.6f scalar(__scinference_ub) as txt "]"
            di as txt "  Folds         : K = " as res %9.0f `k' ///
                as txt ", fold size = " as res %9.0f scalar(__scinference_fold_size) ///
                as txt ", df = " as res %9.0f scalar(__scinference_ci_df)
        }

        scalar drop __scinference_att __scinference_se __scinference_lb ///
            __scinference_ub __scinference_t_hat __scinference_ci_df ///
            __scinference_fold_size
        if ("`estimation'" == "sc") {
            scalar drop __sc_sc_maxiter __sc_sc_maxdelta __sc_sc_wsum_min ///
                __sc_sc_wsum_max __sc_sc_wmin
        }
        local __scinference_handled 1
    }

    if (`__scinference_handled' == 0) {
        di as err "requested scinference algorithm is outside the documented Stata command contract"
        exit 498
    }

    return local inference_method "`inference'"
    return local estimation_method "`estimation'"
    return local permutation_method "`permutation'"
end

mata:
void _scinference_block_pvalue(
    string scalar residvar,
    string scalar touse,
    real scalar T0,
    real scalar T1)
{
    real colvector u_hat, u_circ, S_vec, abs_u, cs
    real scalar T, p_val

    T = T0 + T1
    u_hat = st_data(., residvar, touse)
    u_circ = u_hat \ u_hat

    // Vectorized moving-block sum via cumulative sum sliding window
    // Equivalent to: for (s=1; s<=T; s++) S_vec[s] = sum(abs(u_circ[s..(s+T1-1)]))
    // Complexity reduced from O(T*T1) to O(T)
    //
    // Original loop implementation (reference):
    //   S_vec = J(T, 1, .)
    //   for (s = 1; s <= T; s++) {
    //       S_vec[s] = sum(abs(u_circ[s..(s + T1 - 1)]))
    //   }
    abs_u = abs(u_circ)
    cs = quadrunningsum(abs_u)
    S_vec = cs[T1..(T + T1 - 1)] - (0 \ cs[1..(T - 1)])

    p_val = mean(S_vec :>= S_vec[T0 + 1])

    st_numscalar("__scinference_p_val", p_val)
    st_numscalar("__scinference_observed_stat", S_vec[T0 + 1])
    st_numscalar("__scinference_stat_min", min(S_vec))
    st_numscalar("__scinference_stat_max", max(S_vec))
}

void _scinference_did_residuals(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    string scalar residvar)
{
    real colvector Y1, Y0_row_means, D, resid
    real matrix Y0
    real scalar mu

    Y1 = st_data(., treated, touse)
    Y0 = st_data(., tokens(controls), touse)
    Y0_row_means = mean(Y0')'
    D = Y1 - Y0_row_means
    mu = mean(D)
    resid = D :- mu

    st_store(., residvar, touse, resid)
    st_numscalar("__scinference_resid_mean", mu)
}

void _scinference_iid_pvalue(
    string scalar residvar,
    string scalar touse,
    real scalar T0,
    real scalar T1,
    real scalar n_perm,
    real scalar show_progress)
{
    real colvector u_hat, abs_u, S_vec
    real matrix draw_order
    real scalar T, r, Sq, extreme_count

    T = T0 + T1
    u_hat = st_data(., residvar, touse)
    abs_u = abs(u_hat)
    Sq = sum(abs_u[(T0 + 1)..T])
    S_vec = J(n_perm, 1, .)
    extreme_count = 0

    for (r = 1; r <= n_perm; r++) {
        draw_order = order(runiform(T, 1), 1)
        S_vec[r] = sum(abs_u[draw_order[(T0 + 1)..T]])
        extreme_count = extreme_count + (S_vec[r] >= Sq)
        if (show_progress) {
            if (mod(r, 1000) == 0) {
                printf(".")
                displayflush()
            }
        }
    }
    if (show_progress) printf("\n")

    st_numscalar("__scinference_p_val", (1 + extreme_count) / (n_perm + 1))
    st_numscalar("__scinference_observed_stat", Sq)
    st_numscalar("__scinference_stat_min", min(S_vec))
    st_numscalar("__scinference_stat_max", max(S_vec))
    st_numscalar("__scinference_iid_extreme_count", extreme_count)
}

void _scinference_did_ci(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    real scalar T0,
    real scalar T1,
    real scalar alpha,
    string scalar cigrid)
{
    real colvector Y1, y0_mean, grid, ps, accepted, lb, ub
    real colvector c, slope, abs_post
    real matrix Y0, Y0_temp, abs_resid, comparisons, resid_mat
    string rowvector control_tokens
    real scalar t, min_p, max_p, mu0, n

    control_tokens = tokens(controls)
    Y1 = st_data(., treated, touse)
    Y0 = st_data(., control_tokens, touse)
    grid = strtoreal(tokens(cigrid))'
    lb = J(T1, 1, .)
    ub = J(T1, 1, .)
    min_p = .
    max_p = .
    n = T0 + 1

    for (t = 1; t <= T1; t++) {
        // Build (T0+1)-length window for period t
        Y0_temp = Y0[1..T0, .] \ Y0[T0 + t, .]
        y0_mean = mean(Y0_temp')'

        // Compute constants for residual linearity in grid[g]:
        //   resid_i(g) = c_i + slope_i * grid[g]
        // where c_i = (Y1_i - y0_mean_i) - mu0 for pre-treatment
        //       mu0 = mean of (y1_temp - y0_mean) when grid=0
        mu0 = (sum(Y1[1..T0] :- y0_mean[1..T0]) + Y1[T0 + t] - y0_mean[n]) / n
        c = (Y1[1..T0] :- y0_mean[1..T0] :- mu0) \ (Y1[T0 + t] - y0_mean[n] - mu0)
        slope = J(T0, 1, 1/n) \ (-T0/n)

        // Vectorized: resid_mat[i,g] = c[i] + slope[i] * grid[g]
        // Pre-treatment slope = +1/n (grid reduces mean, increasing pre-resid)
        // Post-treatment slope = -T0/n (grid subtracts from y1, reduces post-resid)
        resid_mat = c :+ slope * grid'

        // Compute p-values for all grid points simultaneously
        abs_resid = abs(resid_mat)
        abs_post = abs_resid[n, .]  // 1 x G row vector
        comparisons = abs_resid :>= J(n, 1, 1) * abs_post
        ps = (colsum(comparisons) / n)'

        // Track min/max p-values (vectorized)
        if (missing(min_p)) {
            min_p = min(ps)
            max_p = max(ps)
        }
        else {
            if (min(ps) < min_p) min_p = min(ps)
            if (max(ps) > max_p) max_p = max(ps)
        }

        accepted = select(grid, ps :> alpha)
        if (rows(accepted) > 0) {
            lb[t] = min(accepted)
            ub[t] = max(accepted)
        }
    }

    st_matrix("__scinference_lb", lb')
    st_matrix("__scinference_ub", ub')
    st_numscalar("__scinference_ci_grid_n", rows(grid))
    st_numscalar("__scinference_ci_p_min", min_p)
    st_numscalar("__scinference_ci_p_max", max_p)
}

void _scinference_sc_ci(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    real scalar T0,
    real scalar T1,
    real scalar alpha,
    string scalar cigrid)
{
    real colvector Y1, y1_temp, resid, grid, ps, accepted, lb, ub, w
    real matrix Y0, Y0_temp
    string rowvector control_tokens
    real scalar t, g, p, min_p, max_p, obj
    real scalar wsum_min, wsum_max, wmin, obj_min, obj_max

    control_tokens = tokens(controls)
    Y1 = st_data(., treated, touse)
    Y0 = st_data(., control_tokens, touse)
    grid = strtoreal(tokens(cigrid))'
    lb = J(T1, 1, .)
    ub = J(T1, 1, .)
    min_p = .
    max_p = .
    wsum_min = .
    wsum_max = .
    wmin = .
    obj_min = .
    obj_max = .
    st_numscalar("__sc_sc_maxiter", 0)
    st_numscalar("__sc_sc_maxdelta", 0)

    for (t = 1; t <= T1; t++) {
        y1_temp = Y1[1..T0] \ Y1[T0 + t]
        Y0_temp = Y0[1..T0, .] \ Y0[T0 + t, .]
        ps = J(rows(grid), 1, .)

        for (g = 1; g <= rows(grid); g++) {
            y1_temp[T0 + 1] = Y1[T0 + t] - grid[g]
            w = _scinference_sc_weights(y1_temp, Y0_temp)
            resid = y1_temp - Y0_temp * w
            obj = sum(resid:^2)
            p = mean(abs(resid) :>= abs(resid[T0 + 1]))
            ps[g] = p
            if (missing(min_p) | p < min_p) min_p = p
            if (missing(max_p) | p > max_p) max_p = p
            if (missing(wsum_min) | sum(w) < wsum_min) wsum_min = sum(w)
            if (missing(wsum_max) | sum(w) > wsum_max) wsum_max = sum(w)
            if (missing(wmin) | min(w) < wmin) wmin = min(w)
            if (missing(obj_min) | obj < obj_min) obj_min = obj
            if (missing(obj_max) | obj > obj_max) obj_max = obj
        }

        accepted = select(grid, ps :> alpha)
        if (rows(accepted) > 0) {
            lb[t] = min(accepted)
            ub[t] = max(accepted)
        }
    }

    st_matrix("__scinference_lb", lb')
    st_matrix("__scinference_ub", ub')
    st_numscalar("__scinference_ci_grid_n", rows(grid))
    st_numscalar("__scinference_ci_p_min", min_p)
    st_numscalar("__scinference_ci_p_max", max_p)
    st_numscalar("__sc_sc_ci_maxiter", st_numscalar("__sc_sc_maxiter"))
    st_numscalar("__sc_sc_ci_maxdelta", st_numscalar("__sc_sc_maxdelta"))
    st_numscalar("__sc_sc_ci_wsum_min", wsum_min)
    st_numscalar("__sc_sc_ci_wsum_max", wsum_max)
    st_numscalar("__sc_sc_ci_wmin", wmin)
    st_numscalar("__sc_sc_ci_objective_min", obj_min)
    st_numscalar("__sc_sc_ci_objective_max", obj_max)
}

void _scinference_classo_ci(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    real scalar T0,
    real scalar T1,
    real scalar alpha,
    string scalar cigrid)
{
    real colvector Y1, y1_temp, resid, grid, ps, accepted, lb, ub, b
    real matrix Y0, Y0_temp
    string rowvector control_tokens
    real scalar t, g, p, min_p, max_p, intercept, obj, gap
    real scalar l1_min, l1_max, slope_max_abs, obj_min, obj_max, gap_max
    real scalar intercept_min, intercept_max

    control_tokens = tokens(controls)
    Y1 = st_data(., treated, touse)
    Y0 = st_data(., control_tokens, touse)
    grid = strtoreal(tokens(cigrid))'
    lb = J(T1, 1, .)
    ub = J(T1, 1, .)
    min_p = .
    max_p = .
    l1_min = .
    l1_max = .
    slope_max_abs = .
    obj_min = .
    obj_max = .
    gap_max = .
    intercept_min = .
    intercept_max = .
    st_numscalar("__sc_classo_maxiter", 0)
    st_numscalar("__sc_classo_maxdelta", 0)

    for (t = 1; t <= T1; t++) {
        y1_temp = Y1[1..T0] \ Y1[T0 + t]
        Y0_temp = Y0[1..T0, .] \ Y0[T0 + t, .]
        ps = J(rows(grid), 1, .)

        for (g = 1; g <= rows(grid); g++) {
            y1_temp[T0 + 1] = Y1[T0 + t] - grid[g]
            b = _scinference_classo_slopes(y1_temp, Y0_temp)
            intercept = mean(y1_temp :- Y0_temp * b)
            resid = y1_temp :- intercept :- Y0_temp * b
            obj = sum(resid:^2)
            gap = _scinference_classo_gap(y1_temp, Y0_temp, b, resid)
            p = mean(abs(resid) :>= abs(resid[T0 + 1]))
            ps[g] = p

            if (missing(min_p) | p < min_p) min_p = p
            if (missing(max_p) | p > max_p) max_p = p
            if (missing(l1_min) | sum(abs(b)) < l1_min) l1_min = sum(abs(b))
            if (missing(l1_max) | sum(abs(b)) > l1_max) l1_max = sum(abs(b))
            if (missing(slope_max_abs) | max(abs(b)) > slope_max_abs) slope_max_abs = max(abs(b))
            if (missing(obj_min) | obj < obj_min) obj_min = obj
            if (missing(obj_max) | obj > obj_max) obj_max = obj
            if (missing(gap_max) | gap > gap_max) gap_max = gap
            if (missing(intercept_min) | intercept < intercept_min) intercept_min = intercept
            if (missing(intercept_max) | intercept > intercept_max) intercept_max = intercept
        }

        accepted = select(grid, ps :> alpha)
        if (rows(accepted) > 0) {
            lb[t] = min(accepted)
            ub[t] = max(accepted)
        }
    }

    st_matrix("__scinference_lb", lb')
    st_matrix("__scinference_ub", ub')
    st_numscalar("__scinference_ci_grid_n", rows(grid))
    st_numscalar("__scinference_ci_p_min", min_p)
    st_numscalar("__scinference_ci_p_max", max_p)
    st_numscalar("__sc_classo_ci_maxiter", st_numscalar("__sc_classo_maxiter"))
    st_numscalar("__sc_classo_ci_maxdelta", st_numscalar("__sc_classo_maxdelta"))
    st_numscalar("__sc_classo_ci_l1_min", l1_min)
    st_numscalar("__sc_classo_ci_l1_max", l1_max)
    st_numscalar("__sc_classo_ci_slope_max_abs", slope_max_abs)
    st_numscalar("__sc_classo_ci_objective_min", obj_min)
    st_numscalar("__sc_classo_ci_objective_max", obj_max)
    st_numscalar("__sc_classo_ci_objective_gap_max", gap_max)
    st_numscalar("__sc_classo_ci_intercept_min", intercept_min)
    st_numscalar("__sc_classo_ci_intercept_max", intercept_max)
}

void _scinference_ttest(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    real scalar T0,
    real scalar T1,
    real scalar K,
    real scalar alpha,
    string scalar estimation)
{
    real colvector Y1, Y1_post, Y0_post_mean, tau_vec
    real matrix Y0, Y0_post, Y0_pre
    real scalar T01, r, k, base, start_idx, end_idx, att, se, t_hat, crit
    real scalar max_iter, max_delta, weight_sum_min, weight_sum_max, weight_min
    real scalar save_maxiter, save_maxdelta
    real rowvector Hk, train
    real colvector w

    T01 = T0 + T1
    r = floor(T0 / K)
    if (T1 < r) r = T1

    Y1 = st_data(., treated, touse)
    Y0 = st_data(., tokens(controls), touse)
    Y1_post = Y1[(T0 + 1)..T01]
    Y0_post = Y0[(T0 + 1)..T01, .]
    Y0_post_mean = mean(Y0_post')'
    Y0_pre = Y0[1..T0, .]
    tau_vec = J(K, 1, .)
    max_iter = 0
    max_delta = 0
    weight_sum_min = .
    weight_sum_max = .
    weight_min = .

    if (estimation == "sc") {
        st_numscalar("__sc_sc_maxiter", 0)
        st_numscalar("__sc_sc_maxdelta", 0)
    }

    for (k = 1; k <= K; k++) {
        base = T0 - (r * K)
        start_idx = base + ((k - 1) * r) + 1
        end_idx = base + (k * r)
        Hk = start_idx..end_idx
        if (estimation == "did") {
            tau_vec[k] = mean(Y1_post - Y0_post_mean) - mean(Y1[Hk] - mean(Y0[Hk, .]')')
        }
        else {
            train = _scinference_complement_indices(T0, Hk)
            w = _scinference_sc_weights(Y1[train], Y0_pre[train, .])
            tau_vec[k] = mean(Y1_post - Y0_post * w) - mean(Y1[Hk] - Y0[Hk, .] * w)
            if (st_numscalar("__sc_sc_maxiter") > max_iter) max_iter = st_numscalar("__sc_sc_maxiter")
            if (st_numscalar("__sc_sc_maxdelta") > max_delta) max_delta = st_numscalar("__sc_sc_maxdelta")
            if (missing(weight_sum_min) | sum(w) < weight_sum_min) weight_sum_min = sum(w)
            if (missing(weight_sum_max) | sum(w) > weight_sum_max) weight_sum_max = sum(w)
            if (missing(weight_min) | min(w) < weight_min) weight_min = min(w)
        }
    }

    att = mean(tau_vec)
    se = sqrt(1 + ((K * r) / T1)) * sqrt(variance(tau_vec)) / sqrt(K)
    t_hat = att / se
    crit = invttail(K - 1, alpha / 2)

    st_numscalar("__scinference_att", att)
    st_numscalar("__scinference_se", se)
    st_numscalar("__scinference_lb", att - crit * se)
    st_numscalar("__scinference_ub", att + crit * se)
    st_numscalar("__scinference_t_hat", t_hat)
    st_numscalar("__scinference_ci_df", K - 1)
    st_numscalar("__scinference_fold_size", r)
    if (estimation == "sc") {
        st_numscalar("__sc_sc_maxiter", max_iter)
        st_numscalar("__sc_sc_maxdelta", max_delta)
        st_numscalar("__sc_sc_wsum_min", weight_sum_min)
        st_numscalar("__sc_sc_wsum_max", weight_sum_max)
        st_numscalar("__sc_sc_wmin", weight_min)
    }

    // Save full-sample weights and fold estimates for post-estimation
    st_matrix("__scinference_tau_vec", tau_vec')
    if (estimation == "sc") {
        // Temporarily save fold diagnostics before full-sample solve
        save_maxiter = max_iter
        save_maxdelta = max_delta
        w = _scinference_sc_weights(Y1[1..T0], Y0_pre)
        st_matrix("__scinference_weights", w')
        st_numscalar("__scinf_ttest_intercept", 0)
        // Restore fold diagnostics
        st_numscalar("__sc_sc_maxiter", save_maxiter)
        st_numscalar("__sc_sc_maxdelta", save_maxdelta)
    }
    else {
        st_matrix("__scinference_weights", J(1, cols(Y0), 1/cols(Y0)))
        st_numscalar("__scinf_ttest_intercept", mean(Y1[1..T0] - mean(Y0_pre')'))
    }
}

void _scinference_sc_residuals(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    string scalar residvar)
{
    real colvector Y1, w, resid
    real matrix Y0

    Y1 = st_data(., treated, touse)
    Y0 = st_data(., tokens(controls), touse)
    w = _scinference_sc_weights(Y1, Y0)
    resid = Y1 - Y0 * w

    st_store(., residvar, touse, resid)
    st_numscalar("__sc_sc_wsum", sum(w))
    st_numscalar("__sc_sc_wmin", min(w))
    st_numscalar("__sc_sc_objective", sum(resid:^2))
    st_matrix("__scinference_weights", w')
}

void _scinference_classo_residuals(
    string scalar treated,
    string scalar controls,
    string scalar touse,
    string scalar residvar)
{
    real colvector Y1, b, resid
    real matrix Y0
    real scalar intercept

    Y1 = st_data(., treated, touse)
    Y0 = st_data(., tokens(controls), touse)
    b = _scinference_classo_slopes(Y1, Y0)
    intercept = mean(Y1 :- Y0 * b)
    resid = Y1 :- intercept :- Y0 * b

    st_store(., residvar, touse, resid)
    st_numscalar("__sc_classo_intercept", intercept)
    st_numscalar("__sc_classo_l1", sum(abs(b)))
    st_numscalar("__sc_classo_slope_max_abs", max(abs(b)))
    st_numscalar("__sc_classo_objective", sum(resid:^2))
    st_numscalar("__sc_classo_objective_gap", _scinference_classo_gap(Y1, Y0, b, resid))
    st_matrix("__scinference_weights", b')
}

real rowvector _scinference_complement_indices(real scalar n, real rowvector omit)
{
    real rowvector all, mask

    // Vectorized set complement: O(n) instead of O(n * |omit|)
    all = 1..n
    mask = J(1, n, 1)
    mask[omit] = J(1, cols(omit), 0)
    return(select(all, mask))
}

real colvector _scinference_sc_weights(
    real colvector y,
    real matrix X)
{
    real colvector w, w_old, candidate, resid, grad, active_idx
    real colvector sse_all, cand_active, w_active, alpha_vec, neg_idx
    real scalar j, k, iter, inner, max_iter, gap_tol, zero_tol, delta
    real scalar best_idx, fw_idx, grad_w, gap_fw
    real scalar alpha, alpha_j, wsum, min_active

    max_iter = 1000
    gap_tol = 1e-10
    zero_tol = 1e-12
    if (cols(X) == 0) {
        st_numscalar("__sc_sc_maxiter", 0)
        st_numscalar("__sc_sc_maxdelta", 0)
        return(J(0, 1, .))
    }
    if (cols(X) == 1) {
        st_numscalar("__sc_sc_maxiter", 0)
        st_numscalar("__sc_sc_maxdelta", 0)
        return(J(1, 1, 1))
    }

    // Vectorized initial column selection: ||y - X_j||^2 for all j
    // = y'y - 2*X'y + colsum(X:^2) (O(T*J) instead of O(T*J^2) from cross(X,X))
    sse_all = J(cols(X), 1, cross(y, y)) - 2 * cross(X, y) + colsum(X:^2)'
    minindex(sse_all, 1, best_idx, j)
    best_idx = best_idx[1]
    w = J(cols(X), 1, 0)
    w[best_idx] = 1
    active_idx = selectindex(w :> 0)

    delta = 0
    for (iter = 1; iter <= max_iter; iter++) {
        w_old = w

        for (inner = 1; inner <= cols(X); inner++) {
            candidate = _scinference_sc_solve_active(y, X, active_idx)
            min_active = min(candidate[active_idx])
            if (min_active >= -zero_tol) {
                w = candidate :* (candidate :>= zero_tol)
                wsum = sum(w)
                if (wsum > 0) w = w / wsum
                active_idx = selectindex(w :> 0)
                break
            }

            // Vectorized step-size (away-step): find max feasible alpha
            w_active = w[active_idx]
            cand_active = candidate[active_idx]
            neg_idx = selectindex(cand_active :< -zero_tol)
            if (rows(neg_idx) > 0) {
                alpha_vec = w_active[neg_idx] :/ (w_active[neg_idx] - cand_active[neg_idx])
                alpha = min((1 \ alpha_vec))
            }
            else {
                alpha = 1
            }
            w = w + alpha * (candidate - w)
            w = w :* (w :>= zero_tol)
            active_idx = selectindex(w :> 0)
            if (rows(active_idx) == 0) {
                w[best_idx] = 1
                active_idx = selectindex(w :> 0)
                break
            }
        }

        delta = max(abs(w - w_old))
        resid = X * w - y
        grad = 2 * cross(X, resid)

        // Vectorized Frank-Wolfe direction: argmin_j grad[j]
        minindex(grad, 1, fw_idx, j)
        fw_idx = fw_idx[1]

        // Frank-Wolfe duality gap (exact convergence criterion)
        grad_w = cross(w, grad)
        gap_fw = grad_w - grad[fw_idx]
        if (gap_fw < gap_tol) {
            delta = 0
            break
        }

        if (!anyof(active_idx, fw_idx)) {
            active_idx = active_idx \ fw_idx
            w[fw_idx] = 0
        }
    }

    if (iter > max_iter) iter = max_iter
    if (iter > st_numscalar("__sc_sc_maxiter")) st_numscalar("__sc_sc_maxiter", iter)
    if (delta > st_numscalar("__sc_sc_maxdelta")) st_numscalar("__sc_sc_maxdelta", delta)

    return(w)
}

real colvector _scinference_sc_solve_active(
    real colvector y,
    real matrix X,
    real colvector active_idx)
{
    real colvector w, z, rhs
    real matrix Z, G
    real scalar m, anchor

    w = J(cols(X), 1, 0)
    m = rows(active_idx)
    if (m == 1) {
        w[active_idx[1]] = 1
        return(w)
    }

    // Vectorized Z construction: Z = X[., active\anchor] - X[., anchor]
    anchor = active_idx[m]
    Z = X[., active_idx[1..m-1]] :- X[., anchor]
    rhs = y :- X[., anchor]
    // Solve normal equations: (Z'Z)z = Z'rhs
    G = invsym(cross(Z, Z))
    z = G * cross(Z, rhs)
    // Vectorized weight assignment
    w[active_idx[1..m-1]] = z
    w[anchor] = 1 - sum(z)
    return(w)
}

real colvector _scinference_classo_slopes(
    real colvector y,
    real matrix X)
{
    real colvector b, z, yc
    real matrix Xc, A
    real scalar p, xtx_trace

    b = J(cols(X), 1, 0)
    yc = y :- mean(y)
    Xc = X :- mean(X)
    xtx_trace = trace(cross(Xc, Xc))

    if (xtx_trace <= 0) {
        st_numscalar("__sc_classo_maxiter", 0)
        st_numscalar("__sc_classo_maxdelta", 0)
        return(b)
    }

    p = cols(Xc)
    A = Xc, -Xc, J(rows(Xc), 1, 0)
    st_numscalar("__sc_sc_maxiter", 0)
    st_numscalar("__sc_sc_maxdelta", 0)
    z = _scinference_sc_weights(yc, A)
    b = z[1..p] - z[(p + 1)..(2 * p)]

    if (st_numscalar("__sc_sc_maxiter") > st_numscalar("__sc_classo_maxiter")) {
        st_numscalar("__sc_classo_maxiter", st_numscalar("__sc_sc_maxiter"))
    }
    if (st_numscalar("__sc_sc_maxdelta") > st_numscalar("__sc_classo_maxdelta")) {
        st_numscalar("__sc_classo_maxdelta", st_numscalar("__sc_sc_maxdelta"))
    }

    return(b)
}

real scalar _scinference_classo_gap(
    real colvector y,
    real matrix X,
    real colvector b,
    real colvector resid)
{
    real matrix Xc
    real colvector xtr

    Xc = X :- mean(X)
    xtr = cross(Xc, resid)
    return(max(abs(xtr)) - cross(b, xtr))
}

// =============================================================
// State storage for post-estimation commands
// =============================================================

void _scinference_store_state(
    string scalar estimation,
    string scalar inference,
    real scalar T0,
    real scalar T1,
    real scalar K,
    real scalar intercept,
    string scalar treated,
    string scalar controls,
    string scalar touse)
{
    external string scalar __scinf_st_estimation
    external string scalar __scinf_st_inference
    external real scalar __scinf_st_T0
    external real scalar __scinf_st_T1
    external real scalar __scinf_st_K
    external real scalar __scinf_st_intercept
    external real colvector __scinf_st_weights
    external real colvector __scinf_st_tau_vec
    external real colvector __scinf_st_obs_idx
    external real scalar __scinf_st_N
    external string scalar __scinf_st_treated
    external string scalar __scinf_st_controls
    external string scalar __scinf_st_varfingerprint

    __scinf_st_estimation = estimation
    __scinf_st_inference = inference
    __scinf_st_T0 = T0
    __scinf_st_T1 = T1
    __scinf_st_K = K
    __scinf_st_intercept = intercept
    __scinf_st_weights = st_matrix("__scinference_weights")'
    if (inference == "ttest") {
        __scinf_st_tau_vec = st_matrix("__scinference_tau_vec")'
    }
    else {
        __scinf_st_tau_vec = J(0, 1, .)
    }
    __scinf_st_obs_idx = selectindex(st_data(., touse))
    __scinf_st_N = st_nobs()
    __scinf_st_treated = treated
    __scinf_st_controls = controls
    __scinf_st_varfingerprint = treated + " " + controls
}

end


