library(suitedidintR)
base <- if(dir.exists("tests/fixtures")) "tests/fixtures/upstream_20261211" else "fixtures/upstream_20261211"
ref <- read.csv(file.path(base,"release.csv"))
for(i in seq_len(nrow(ref))) {
 row <- ref[i,]; d <- read.csv(file.path(base,paste0(row$design,".csv")))
 if(row$deletion>0) d <- d[d$state!=row$deletion,]
 f <- suite_didint(d,"y","time","state",gvar="g",covariates=if(row$adjusted)c("x1","x2")else character(),
     inference=if(row$deletion==0)"jackknife" else "point")
 stopifnot(abs(f$estimate-row$estimate)<2e-11)
 if(row$deletion==0) stopifnot(abs(f$jackknife$standard_error-row$jackknife_se)<2e-11,
     length(f$jackknife$delete_estimates)==8,f$jackknife$df==7)
}
ref <- read.csv(file.path(base,"ccc_release.csv"))
for(i in seq_len(nrow(ref))) {
 row <- ref[i,]; d <- read.csv(file.path(base,paste0(row$design,".csv")))
 if(row$deletion>0) d <- d[d$state!=row$deletion,]
 f <- suite_didint(d,"y","time","state",gvar="g",covariates=c("x1","x2"),
     ccc=if(row$ccc=="region")"state" else row$ccc,inference=if(row$deletion==0)"jackknife" else "point")
 stopifnot(abs(f$estimate-row$estimate)<2e-11)
 if(row$deletion==0) stopifnot(abs(f$jackknife$standard_error-row$jackknife_se)<2e-11)
}
cat("PASS published DID-INT 0.11.0: 54 integrated and 72 CCC comparisons\n")
