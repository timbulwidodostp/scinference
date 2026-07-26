*! version 0.1.0 12jun2026
*! Post-estimation diagnostics command for scinference
*!
*! Usage:
*!   scinference_estat subcmd
*!
*! Subcommands:
*!   residuals  - Display residual statistics (pre/post)
*!   rmspe      - Display RMSPE (pre/post/ratio)
*!   weights    - Display estimation weights (SC/CLasso only)
*!   folds      - Display fold estimates (ttest only)
*!
*! Mathematical definitions:
*!   RMSPE_pre  = sqrt(1/T0 * sum_{t=1}^{T0} u_t^2)
*!   RMSPE_post = sqrt(1/T1 * sum_{t=T0+1}^{T} u_t^2)
*!   ratio      = RMSPE_post / RMSPE_pre

program define scinference_estat, rclass
    version 16.0

    gettoken subcmd rest : 0

    if ("`subcmd'" == "") {
        di as err "subcommand required: residuals, rmspe, weights, or folds"
        exit 198
    }

    local subcmd = lower("`subcmd'")
    if !inlist("`subcmd'", "residuals", "rmspe", "weights", "folds") {
        di as err "unknown subcommand: `subcmd'"
        di as err "allowed: residuals, rmspe, weights, folds"
        exit 198
    }

    // Verify that scinference state exists
    mata: st_numscalar("__scinf_check", _scinference_estat_has_state())
    if (scalar(__scinf_check) == 0) {
        scalar drop __scinf_check
        di as err "no scinference estimation results found"
        di as err "run scinference before calling scinference_estat"
        exit 301
    }
    scalar drop __scinf_check

    if ("`subcmd'" == "residuals") {
        _scinference_estat_residuals_cmd
        return scalar pre_mean = scalar(__scinf_pre_mean)
        return scalar pre_sd = scalar(__scinf_pre_sd)
        return scalar pre_max_abs = scalar(__scinf_pre_max_abs)
        return scalar pre_rmspe = scalar(__scinf_pre_rmspe)
        return scalar post_mean = scalar(__scinf_post_mean)
        return scalar post_sd = scalar(__scinf_post_sd)
        return scalar post_max_abs = scalar(__scinf_post_max_abs)
        return scalar post_rmspe = scalar(__scinf_post_rmspe)
        scalar drop __scinf_pre_mean __scinf_pre_sd __scinf_pre_max_abs ///
            __scinf_pre_rmspe __scinf_post_mean __scinf_post_sd ///
            __scinf_post_max_abs __scinf_post_rmspe
    }
    else if ("`subcmd'" == "rmspe") {
        _scinference_estat_rmspe_cmd
        return scalar pre_rmspe = scalar(__scinf_pre_rmspe)
        return scalar post_rmspe = scalar(__scinf_post_rmspe)
        if (scalar(__scinf_pre_rmspe) > 1e-16) {
            return scalar ratio = scalar(__scinf_post_rmspe) / scalar(__scinf_pre_rmspe)
        }
        scalar drop __scinf_pre_mean __scinf_pre_sd __scinf_pre_max_abs ///
            __scinf_pre_rmspe __scinf_post_mean __scinf_post_sd ///
            __scinf_post_max_abs __scinf_post_rmspe
    }
    else if ("`subcmd'" == "weights") {
        _scinference_estat_weights_cmd
        return scalar n_controls = scalar(__scinf_ret_n_controls)
        return scalar n_nonzero = scalar(__scinf_ret_n_nonzero)
        capture {
            return scalar weight_sum = scalar(__scinf_ret_weight_sum)
        }
        capture {
            return scalar l1_norm = scalar(__scinf_ret_l1_norm)
        }
        return matrix weights = __scinf_wt_display
        capture scalar drop __scinf_ret_n_controls __scinf_ret_n_nonzero ///
            __scinf_ret_weight_sum __scinf_ret_l1_norm
        capture matrix drop __scinf_wt_display
    }
    else if ("`subcmd'" == "folds") {
        _scinference_estat_folds_cmd
        return scalar att = scalar(__scinf_ret_att)
        return scalar se = scalar(__scinf_ret_se)
        return scalar K = scalar(__scinf_ret_K)
        return scalar fold_size = scalar(__scinf_ret_fold_size)
        return matrix tau_vec = __scinf_tau_display
        capture scalar drop __scinf_ret_att __scinf_ret_se ///
            __scinf_ret_K __scinf_ret_fold_size
        capture scalar drop __scinf_K_val __scinf_T0_val __scinf_T1_val
        capture matrix drop __scinf_tau_display
    }
end

// ============================================================
// residuals subcommand
// ============================================================
program define _scinference_estat_residuals_cmd, rclass
    version 16.0

    // Compute residual statistics via Mata
    mata: _scinf_estat_compute_resid()

    di as txt ""
    di as txt "Residual diagnostics (u_t = Y1_t - P_hat_t^N)"
    di as txt "{hline 50}"
    di as txt "                       Pre-treatment  Post-treatment"
    di as txt "{hline 50}"
    di as txt "  Mean              " ///
        as res %13.6f scalar(__scinf_pre_mean) ///
        as res %15.6f scalar(__scinf_post_mean)
    di as txt "  Std. Dev.         " ///
        as res %13.6f scalar(__scinf_pre_sd) ///
        as res %15.6f scalar(__scinf_post_sd)
    di as txt "  Max |residual|    " ///
        as res %13.6f scalar(__scinf_pre_max_abs) ///
        as res %15.6f scalar(__scinf_post_max_abs)
    di as txt "  RMSPE             " ///
        as res %13.6f scalar(__scinf_pre_rmspe) ///
        as res %15.6f scalar(__scinf_post_rmspe)
    di as txt "{hline 50}"

end

// ============================================================
// rmspe subcommand
// ============================================================
program define _scinference_estat_rmspe_cmd, rclass
    version 16.0

    // Compute residual statistics via Mata
    mata: _scinf_estat_compute_resid()

    local pre_rmspe = scalar(__scinf_pre_rmspe)
    local post_rmspe = scalar(__scinf_post_rmspe)
    if (`pre_rmspe' > 1e-16) {
        local ratio = `post_rmspe' / `pre_rmspe'
    }
    else {
        local ratio = .
    }

    di as txt ""
    di as txt "Root Mean Squared Prediction Error"
    di as txt "  RMSPE = sqrt(1/T * sum u_t^2)"
    di as txt "{hline 40}"
    di as txt "  Pre-treatment RMSPE  : " as res %12.6f `pre_rmspe'
    di as txt "  Post-treatment RMSPE : " as res %12.6f `post_rmspe'
    di as txt "  Ratio (post/pre)     : " as res %12.6f `ratio'
    di as txt "{hline 40}"

end

// ============================================================
// weights subcommand
// ============================================================
program define _scinference_estat_weights_cmd, rclass
    version 16.0

    // Check estimation method supports weights display
    mata: st_local("__est_method", *findexternal("__scinf_st_estimation"))
    if !inlist("`__est_method'", "sc", "classo") {
        di as err "weights subcommand is only available for estimation(sc) or estimation(classo)"
        exit 198
    }

    // Get weights from Mata external
    mata: st_matrix("__scinf_wt_display", (*findexternal("__scinf_st_weights"))')
    mata: st_local("__controls_str", *findexternal("__scinf_st_controls"))

    local J = colsof(__scinf_wt_display)
    local wt_sum = 0
    local wt_l1 = 0
    local n_nonzero = 0

    di as txt ""
    if ("`__est_method'" == "sc") {
        di as txt "Synthetic control weights (w >= 0, sum w = 1)"
    }
    else {
        di as txt "Constrained lasso slopes (||b||_1 <= 1)"
    }
    di as txt "{hline 50}"
    di as txt "  Control variable" _col(35) "Weight"
    di as txt "{hline 50}"

    tokenize `__controls_str'
    forvalues j = 1/`J' {
        local wj = el(__scinf_wt_display, 1, `j')
        local wt_sum = `wt_sum' + `wj'
        local wt_l1 = `wt_l1' + abs(`wj')
        if (abs(`wj') > 1e-8) {
            local n_nonzero = `n_nonzero' + 1
            di as txt "  ``j''" _col(33) as res %10.6f `wj'
        }
    }

    di as txt "{hline 50}"
    if ("`__est_method'" == "sc") {
        di as txt "  Sum of weights   : " as res %12.8f `wt_sum'
        di as txt "  Nonzero weights  : " as res `n_nonzero' as txt " of " as res `J'
    }
    else {
        di as txt "  L1 norm (||b||_1): " as res %12.8f `wt_l1'
        di as txt "  Nonzero slopes   : " as res `n_nonzero' as txt " of " as res `J'
        mata: st_numscalar("__scinf_intcpt", *findexternal("__scinf_st_intercept"))
        di as txt "  Intercept        : " as res %12.6f scalar(__scinf_intcpt)
        capture scalar drop __scinf_intcpt
    }

    scalar __scinf_ret_n_controls = `J'
    scalar __scinf_ret_n_nonzero = `n_nonzero'
    if ("`__est_method'" == "sc") {
        scalar __scinf_ret_weight_sum = `wt_sum'
    }
    else {
        scalar __scinf_ret_l1_norm = `wt_l1'
    }

end

// ============================================================
// folds subcommand
// ============================================================
program define _scinference_estat_folds_cmd, rclass
    version 16.0

    // Check inference method supports folds display
    mata: st_local("__inf_method", *findexternal("__scinf_st_inference"))
    if ("`__inf_method'" != "ttest") {
        di as err "folds subcommand is only available for inference(ttest)"
        exit 198
    }

    // Get fold estimates from Mata external
    mata: st_matrix("__scinf_tau_display", (*findexternal("__scinf_st_tau_vec"))')
    mata: st_numscalar("__scinf_K_val", *findexternal("__scinf_st_K"))
    mata: st_numscalar("__scinf_T0_val", *findexternal("__scinf_st_T0"))
    mata: st_numscalar("__scinf_T1_val", *findexternal("__scinf_st_T1"))

    local K = scalar(__scinf_K_val)
    local T0 = scalar(__scinf_T0_val)
    local T1 = scalar(__scinf_T1_val)
    local r = floor(`T0' / `K')
    if (`T1' < `r') local r = `T1'

    // Compute ATT and SE from fold estimates
    local tau_sum = 0
    forvalues k = 1/`K' {
        local tau_`k' = el(__scinf_tau_display, 1, `k')
        local tau_sum = `tau_sum' + `tau_`k''
    }
    local att = `tau_sum' / `K'

    // SE = sqrt(1 + Kr/T1) * sqrt(1/(K-1) * sum(tau_k - att)^2) / sqrt(K)
    local ss = 0
    forvalues k = 1/`K' {
        local dev = `tau_`k'' - `att'
        local ss = `ss' + `dev' * `dev'
    }
    local var_tau = `ss' / (`K' - 1)
    local se = sqrt(1 + (`K' * `r') / `T1') * sqrt(`var_tau') / sqrt(`K')

    di as txt ""
    di as txt "Cross-fit t-test fold estimates"
    di as txt "  K = `K', fold size r = `r', T0 = `T0', T1 = `T1'"
    di as txt "{hline 40}"
    di as txt "  Fold" _col(15) "tau_hat_k"
    di as txt "{hline 40}"

    forvalues k = 1/`K' {
        di as txt "   `k'" _col(13) as res %12.6f `tau_`k''
    }

    di as txt "{hline 40}"
    di as txt "  ATT = (1/K) * sum tau_k"
    di as txt "      = " as res %12.6f `att'
    di as txt "  SE  = sqrt(1 + Kr/T1) * sqrt(Var(tau)) / sqrt(K)"
    di as txt "      = " as res %12.6f `se'
    di as txt "  df  = K - 1 = " as res `= `K' - 1'
    di as txt "{hline 40}"

    scalar __scinf_ret_att = `att'
    scalar __scinf_ret_se = `se'
    scalar __scinf_ret_K = `K'
    scalar __scinf_ret_fold_size = `r'

end

// ============================================================
// Mata functions for post-estimation
// ============================================================
mata:

real scalar _scinference_estat_has_state()
{
    pointer scalar p

    p = findexternal("__scinf_st_N")
    if (p == NULL) return(0)
    if (missing(*p)) return(0)
    if (*p <= 0) return(0)

    // Verify variable fingerprint: variables must still exist
    p = findexternal("__scinf_st_varfingerprint")
    if (p != NULL) {
        if (*p != "") {
            if (!_scinf_estat_vars_exist(tokens(*p))) return(0)
        }
    }
    return(1)
}

real scalar _scinf_estat_vars_exist(string rowvector varnames)
{
    real scalar i

    for (i = 1; i <= cols(varnames); i++) {
        if (_st_varindex(varnames[i], 1) == .) return(0)
    }
    return(1)
}

void _scinf_estat_compute_resid()
{
    real colvector Y1, cf, resid, pre_resid, post_resid, weights, obs_idx
    real matrix Y0
    real scalar T0, T1, T, intercept, N
    string scalar estimation, treated, controls

    // Retrieve state from externals via findexternal
    N = *findexternal("__scinf_st_N")
    if (st_nobs() != N) {
        _error("data have changed since scinference was run")
    }

    T0 = *findexternal("__scinf_st_T0")
    T1 = *findexternal("__scinf_st_T1")
    T = T0 + T1

    estimation = *findexternal("__scinf_st_estimation")
    intercept = *findexternal("__scinf_st_intercept")
    weights = *findexternal("__scinf_st_weights")
    obs_idx = *findexternal("__scinf_st_obs_idx")
    treated = *findexternal("__scinf_st_treated")
    controls = *findexternal("__scinf_st_controls")

    Y1 = st_data(obs_idx, treated)
    Y0 = st_data(obs_idx, tokens(controls))

    if (estimation == "did") {
        cf = J(T, 1, intercept) + Y0 * weights
    }
    else if (estimation == "sc") {
        cf = Y0 * weights
    }
    else {
        cf = J(T, 1, intercept) + Y0 * weights
    }

    resid = Y1 - cf
    pre_resid = resid[1..T0]
    post_resid = resid[(T0+1)..T]

    // Store results as scalars
    st_numscalar("__scinf_pre_mean", mean(pre_resid))
    st_numscalar("__scinf_pre_sd", sqrt(variance(pre_resid)))
    st_numscalar("__scinf_pre_max_abs", max(abs(pre_resid)))
    st_numscalar("__scinf_pre_rmspe", sqrt(mean(pre_resid:^2)))
    st_numscalar("__scinf_post_mean", mean(post_resid))
    st_numscalar("__scinf_post_sd", sqrt(variance(post_resid)))
    st_numscalar("__scinf_post_max_abs", max(abs(post_resid)))
    st_numscalar("__scinf_post_rmspe", sqrt(mean(post_resid:^2)))
}

end
