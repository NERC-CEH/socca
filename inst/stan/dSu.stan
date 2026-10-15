data{

  int<lower=1> N;
  int<lower=1> n_u;
  int<lower=1> n_years;
  int<lower=1> n_year;
  int<lower=1> n_survey;
  int<lower=1> n_landuse;
  int<lower=1> seg1;

  vector[N] f_obs;
  vector[N] rho_fe;
  vector[N] z;

  // v_i_u <- dt_landuse$i_u
  array[n_landuse] int v_i_u;

  real z1;

  // mapping from beta/gamma to years
  array[N] int iv_beta_expander;
  array[N] int iv_gamma_expander;
  array[N] int iv_obs_yr_expander;

  // prior pars
  real prior_beta_mean;
  real prior_beta_sd;
  real psi;
  real k_mean;
  real k_sd;
  real logS_t1_mean;
  real logS_t1_sd;
  vector[n_u] logS_mean;
  vector[n_u] logS_sd;
  real sigma;

  // bounds
  real k_lower;
  real k_upper;
  real logS_lower;
  real logS_upper;
  real beta_lower;
  real beta_upper;
  real gamma_lower;
  real gamma_upper;

}

parameters{
  // stock at the very first chronological segment, decoupled from any
  // land-use's equilibrium
  real<lower=logS_lower, upper=logS_upper> log_S_t1;
  // rate
  real<lower=k_lower, upper=k_upper> k;
  // per-land-use-category equilibrium log stocks, one genuine value per
  // category (i_u = 1..n_u), including whichever category is
  // chronologically first
  vector<lower=logS_lower, upper=logS_upper>[n_u] v_logS_eq_u;
  // beta per year
  vector<lower=beta_lower, upper=beta_upper>[n_year] v_beta;
  // one per distinct survey - may outnumber beta's years if any year has more
  // than one survey
  vector<lower=gamma_lower, upper=gamma_upper>[psi>0 ? n_survey : 0] v_gamma;
}

model{

  // set priors
  v_beta ~ normal(prior_beta_mean, prior_beta_sd) T[beta_lower, beta_upper];
  log_S_t1 ~ normal(logS_t1_mean, logS_t1_sd) T[logS_lower, logS_upper];
  v_logS_eq_u ~ normal(logS_mean, logS_sd) T[logS_lower, logS_upper];

  // prior on log rate
  k ~ normal(k_mean, k_sd) T[k_lower, k_upper];

  real decay = exp(-k);
  vector[n_years] v_S_eq = exp(v_logS_eq_u[v_i_u]);
  vector[n_years] v_Sn;

  // the first chronological segment is held flat at S_t1 for its entire
  // duration: with no information about how long that land use had already
  // been in place before the record starts, there is no valid elapsed time
  // to apply the exponential-approach-to-equilibrium formula within this
  // segment

  // assign the first segment
  v_Sn[1:seg1] = rep_vector(exp(log_S_t1), seg1);

  // now loop over all the subsequent years
  for (i in (seg1+1):n_years) {
    v_Sn[i] = v_S_eq[i] - (v_S_eq[i] - v_Sn[i - 1]) * decay;
  }

  // look up the predicted S/beta/gamma for each obs
  vector[N] v_S = v_Sn[iv_obs_yr_expander];
  vector[N] v_beta_o  = v_beta[iv_beta_expander];

  // calculate intercept
  vector[N] v_log_rho_z0 = log((v_S .* v_beta_o) ./ (exp(v_beta_o * z1) - 1.0));
  // linear model for rho
  vector[N] v_rho = exp(v_log_rho_z0 + v_beta_o .* z);
  // f_pred
  vector[N] v_f_pred = v_rho ./ rho_fe;

  // add survey error through gamma/psi only if psi>0
  if(psi>0){
    // gamma's prior is N(0, psi) for every survey
    v_gamma ~ normal(0, psi) T[gamma_lower, gamma_upper];
    vector[N] v_gamma_o = v_gamma[iv_gamma_expander];
    v_f_pred = v_f_pred + v_gamma_o .* v_f_pred;
  }

  f_obs ~ normal(v_f_pred, sigma);
}

//generated quantities{
//
//
//}
