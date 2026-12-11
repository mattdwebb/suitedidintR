library(suitedidintR)
base <- if(dir.exists("tests/fixtures")) "tests/fixtures/upstream_20261211" else "fixtures/upstream_20261211"
ref <- read.csv(file.path(base,"development.csv"))
ref$adjusted <- as.logical(ref$adjusted); stopifnot(!anyNA(ref$adjusted),nrow(ref)==54)
for(i in seq_len(nrow(ref))) {
 row <- ref[i,]; d <- read.csv(file.path(base,paste0(row$design,".csv")))
 if(row$deletion>0) d <- d[d$state!=row$deletion,]
 f <- suite_didint(d,"y","time","state",gvar="g",covariates=if(row$adjusted)c("x1","x2")else character(),
     inference=if(row$deletion==0)"jackknife" else "point")
 stopifnot(abs(f$estimate-row$estimate)<2e-11)
 if(row$deletion==0) stopifnot(abs(f$jackknife$standard_error-row$jackknife_se)<2e-11,
     length(f$jackknife$delete_estimates)==8,f$jackknife$df==7)
}
ref <- read.csv(file.path(base,"ccc_main.csv"))
for(i in seq_len(nrow(ref))) {
 row <- ref[i,]; d <- read.csv(file.path(base,paste0(row$design,".csv")))
 if(row$deletion>0) d <- d[d$state!=row$deletion,]
 f <- suite_didint(d,"y","time","state",gvar="g",covariates=c("x1","x2"),
     ccc=if(row$ccc=="region")"state" else row$ccc,inference=if(row$deletion==0)"jackknife" else "point")
 stopifnot(abs(f$estimate-row$estimate)<2e-11)
 if(row$deletion==0) stopifnot(abs(f$jackknife$standard_error-row$jackknife_se)<2e-11)
}
ref <- read.csv(file.path(base,"internal_jackknife.csv"))
ref$adjusted <- as.logical(ref$adjusted); stopifnot(!anyNA(ref$adjusted),nrow(ref)==99)
cases <- unique(ref[c("design","adjusted","ccc")])
for(i in seq_len(nrow(cases))) {
  key <- cases[i,]; expected <- ref[ref$design==key$design & ref$adjusted==key$adjusted & ref$ccc==key$ccc,]
  stopifnot(nrow(expected)==9)
  d <- read.csv(file.path(base,paste0(key$design,".csv")))
  f <- suite_didint(d,"y","time","state",gvar="g",covariates=if(key$adjusted)c("x1","x2")else character(),
    ccc=if(key$ccc=="region")"state" else key$ccc,inference="jackknife")
  stopifnot(f$jackknife$status=="PASS",abs(f$estimate-expected$estimate[expected$deletion==0])<2e-11,
    max(abs(unname(f$jackknife$delete_estimates)-expected$estimate[expected$deletion>0]))<2e-11,
    abs(f$jackknife$standard_error-expected$jackknife_se[expected$deletion==0])<2e-11)
}
draws <- as.matrix(read.csv(file.path(base,"common_assignments.csv"),header=FALSE))
reference <- read.csv(file.path(base,"common_ri.csv"))
summary <- read.csv(file.path(base,"common_ri_summary.csv"))
reference$adjusted <- as.logical(reference$adjusted); summary$adjusted <- as.logical(summary$adjusted)
for(adjusted in c(FALSE,TRUE)) {
  d <- read.csv(file.path(base,"common.csv"))
  f <- suite_didint(d,"y","time","state",gvar="g",covariates=if(adjusted)c("x1","x2")else character(),
    inference="ri_beta",assignments=draws)
  expected <- reference[reference$adjusted==adjusted & reference$draw>0,]
  stopifnot(nrow(expected)==19,length(f$ri_beta$statistics)==19)
  stopifnot(max(abs(f$ri_beta$statistics-expected$estimate))<2e-11,
    f$ri_beta$hits==summary$hits[summary$adjusted==adjusted],
    f$ri_beta$p_value==summary$p_value[summary$adjusted==adjusted])
}
cat("PASS development DID-INT: 54 physical samples, 72 CCC cases, 99 internal full/deletion estimates, shared RI draws\n")
