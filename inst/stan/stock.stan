data{
  int<lower=1> N;

  vector[N] f_obs;
  vector[N] rho_fe;
  vector[N] z;

  real z1;

  // prior pars
  real prior_beta_mean;
  real prior_beta_sd;
  real psi;
  real logS_mean;
  real logS_sd;
  real sigma;

  // bounds
  real logS_lower;
  real logS_upper;
  real beta_lower;
  real beta_upper;
  real gamma_lower;
  real gamma_upper;
}

parameters{
  // stock
  real<lower=logS_lower, upper=logS_upper> log_S;
  // beta
  real<lower=beta_lower, upper=beta_upper> s_beta;
  // lab error
  vector<lower=gamma_lower, upper=gamma_upper>[psi>0 ? 1 : 0] s_gamma;
}

model{

  real S = exp(log_S);

  real log_rho_z0 = log((S .* s_beta) ./ (exp(s_beta .* z1) - 1));

  vector[N] rho = exp(log_rho_z0 + s_beta .* z);

  vector[N] v_f_pred = rho ./ rho_fe;
  // add survey error through gamma/psi only if psi>0
  if(psi>0){
    // gamma's prior is N(0, psi) for every survey
    s_gamma ~ normal(0, psi) T[gamma_lower, gamma_upper];
    v_f_pred = v_f_pred + s_gamma .* v_f_pred;
  }

  f_obs ~ normal(v_f_pred, sigma);
}

//generated quantities{
//
//
//}
