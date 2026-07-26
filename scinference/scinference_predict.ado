*! version 0.1.0 12jun2026
*! Post-estimation predict command for scinference
*!
*! Usage:
*!   scinference_predict newvar [, counterfactual residuals effect]
*!
*! Description:
*!   Generates predicted values from the most recent scinference estimation.
*!   Must be called after scinference without changing the dataset.
*!
*! Options:
*!   counterfactual  - (default) P_hat_t^N for all T periods
*!   residuals       - u_hat_t = Y1_t - P_hat_t^N for all T periods
*!   effect          - theta_hat_t = Y1_t - P_hat_t^N for post-treatment only
*!                     (missing for pre-treatment periods)
*!
*! Mathematical definitions (arXiv-1712.09089v10):
*!   SC:     P_hat_t^N = sum_j w_j Y_jt  (w >= 0, sum w = 1)
*!   DID:    P_hat_t^N = mu_hat + (1/J) sum_j Y_jt
*!   CLasso: P_hat_t^N = mu_hat + sum_j b_j Y_jt  (||b||_1 <= 1)

program define scinference_predict
    version 16.0

    // Allow empty varlist for better error messages
    syntax [newvarname] [, COUNTERfactual RESIDuals EFfect]

    if "`varlist'" == "" {
        display as error "usage: scinference_predict newvar [, counterfactual | residuals | effect]"
        display as error "  you must specify a new variable name to store results"
        exit 100
    }

    // Check that exactly one option is specified (or none for default)
    local n_opts = ("`counterfactual'" != "") + ("`residuals'" != "") + ("`effect'" != "")
    if (`n_opts' > 1) {
        di as err "only one of counterfactual, residuals, or effect may be specified"
        exit 198
    }

    // Default is counterfactual
    if (`n_opts' == 0) {
        local pred_type "counterfactual"
    }
    else if ("`counterfactual'" != "") {
        local pred_type "counterfactual"
    }
    else if ("`residuals'" != "") {
        local pred_type "residuals"
    }
    else {
        local pred_type "effect"
    }

    // Verify that scinference state exists
    mata: st_numscalar("__scinf_check", _scinference_predict_has_state())
    if (scalar(__scinf_check) == 0) {
        scalar drop __scinf_check
        di as err "no scinference estimation results found"
        di as err "run scinference before calling scinference_predict"
        exit 301
    }
    scalar drop __scinf_check

    // Generate the new variable (initialized to missing)
    quietly gen double `varlist' = .

    // Call Mata to compute and store predicted values
    mata: _scinference_predict_gen("`varlist'", "`pred_type'")

    // Display summary
    di as txt "Prediction type: " as res "`pred_type'"
    quietly summarize `varlist'
    di as txt "  Obs with values: " as res r(N)
    di as txt "  Mean           : " as res %12.6f r(mean)
    di as txt "  Min            : " as res %12.6f r(min)
    di as txt "  Max            : " as res %12.6f r(max)
end

mata:

real scalar _scinference_predict_has_state()
{
    pointer scalar p

    p = findexternal("__scinf_st_N")
    if (p == NULL) return(0)
    if (missing(*p)) return(0)
    return(*p > 0)
}

void _scinference_predict_gen(
    string scalar newvar,
    string scalar pred_type)
{
    real colvector Y1, cf, resid, result, weights, obs_idx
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

    // Compute counterfactual: P_hat_t^N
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

    if (pred_type == "counterfactual") {
        result = cf
    }
    else if (pred_type == "residuals") {
        result = resid
    }
    else {
        // effect: only post-treatment periods
        result = J(T, 1, .)
        result[(T0+1)..T] = resid[(T0+1)..T]
    }

    st_store(obs_idx, newvar, result)
}

end
