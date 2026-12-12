prepare_didint <- function(data,outcome,time,cluster,gvar=NULL,treatment=NULL,
  covariates=character(),unit=NULL,data_mode="auto",weights=NULL,control_group="never",
  weighting="both",ccc="int",adoption="auto") {
  .suite_prepare_inputs(data,outcome,time,cluster,gvar,treatment,covariates,unit,data_mode,
    weights,control_group,weighting,ccc=ccc,adoption=adoption,kind="didint")
}
evaluate_didint <- function(prepared,assignment=NULL,omit=NULL) {
  .suite_evaluate_prepared(prepared,assignment,omit,"didint")
}
delete_didint <- function(prepared,assignment=NULL) .suite_prepared_deletions(prepared,assignment)
