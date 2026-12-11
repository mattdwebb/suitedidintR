# Common adoption: DiDInt.jl 0.12.0 development's group-period regression.
.suite_common <- function(z, a, active, ccc, means, xm, slopes, slope_null) {
  treated <- active[a[active]>0]
  cohorts <- unique(a[treated])
  if(length(cohorts)!=1L) .suite_error("IDENTIFICATION_FAILURE","common adoption requires one surviving cohort")
  post <- z$times>=cohorts
  k <- ncol(z$x)
  own <- matrix(0,z$G,k); by_time <- matrix(0,z$T,k); pooled <- numeric(k)
  own_n <- numeric(z$G); time_n <- numeric(z$T)
  for(i in treated) for(t in which(post & z$n[i,]>0)) {
    own[i,] <- own[i,]+z$n[i,t]*xm[i,t,]
    by_time[t,] <- by_time[t,]+z$n[i,t]*xm[i,t,]
    pooled <- pooled+z$n[i,t]*xm[i,t,]
    own_n[i] <- own_n[i]+z$n[i,t]; time_n[t] <- time_n[t]+z$n[i,t]
  }
  if(sum(own_n)<=0) .suite_error("IDENTIFICATION_FAILURE","no treated post-treatment cell")
  pooled <- pooled/sum(own_n)
  for(i in seq_len(z$G)) own[i,] <- if(own_n[i]>0) own[i,]/own_n[i] else pooled
  for(t in seq_len(z$T)) by_time[t,] <- if(time_n[t]>0) by_time[t,]/time_n[t] else pooled
  used <- which(z$n>0 & row(z$n) %in% active,arr.ind=TRUE)
  state <- used[,1]; tt <- used[,2]; w <- z$n[used]
  d <- as.numeric(state %in% treated & post[tt])
  # Eliminate state effects first; solve only a period-sized system.
  wg <- z$n; wg[setdiff(seq_len(z$G),active),] <- 0
  dg <- outer(seq_len(z$G) %in% treated,post,"&")
  mass <- rowSums(wg); inverse <- ifelse(mass>0,1/pmax(mass,1),0)
  sums <- rowSums(wg*dg)
  h <- diag(colSums(wg),z$T)-crossprod(wg,wg*inverse)
  rhs <- colSums(wg*dg)-as.vector(crossprod(wg,inverse*sums))
  dec <- svd(h); use <- dec$d>1e-12*max(dec$d)
  period <- as.vector(dec$v[,use,drop=FALSE] %*% (crossprod(dec$u[,use,drop=FALSE],rhs)/dec$d[use]))
  region <- inverse*(sums-as.vector(wg %*% period))
  dr <- d-region[state]-period[tt]
  denominator <- sum(w*dr*d)
  if(!is.finite(denominator) || denominator<=1e-11*sum(w*d))
    .suite_error("IDENTIFICATION_FAILURE","common-adoption treatment is absorbed by fixed effects")
  loading <- w*dr/denominator
  value <- means[used]; shifts <- matrix(0,nrow(used),k)
  if(k) for(j in seq_len(nrow(used))) {
    i <- state[j]; t <- tt[j]
    target <- if(i %in% treated) { if(post[t]) xm[i,t,] else own[i,] } else { if(post[t]) by_time[t,] else pooled }
    shifts[j,] <- if(ccc=="int") target-xm[i,t,] else -xm[i,t,]
    value[j] <- value[j]+sum(shifts[j,]*slopes[i,t,])
  }
  if(k) {
    block <- switch(ccc,int=(state-1L)*z$T+tt,state=state,time=tt,hom=rep(1L,length(state)))
    for(ix in split(seq_along(state),block)) {
      contrast <- colSums(shifts[ix,,drop=FALSE]*loading[ix])
      null <- slope_null[[(state[ix[1]]-1L)*z$T+tt[ix[1]]]]
      if(max(abs(contrast %*% null))>1e-9*max(1,abs(contrast)))
        .suite_error("IDENTIFICATION_FAILURE","common-adoption standardization is unidentified")
    }
  }
  cells <- data.frame(cluster=as.character(z$states[state]),t=z$times[tt],
                      cell_weight=w,standardized_outcome=value,treatment=d)
  empty <- data.frame(cluster=character(),g=numeric(),t=numeric(),base_period=numeric(),
                      estimate=numeric(),target_weight=numeric(),pair_weight=numeric(),
                      control_count=integer(),normalized_weight=numeric())
  list(estimate=sum(loading*value),att_st=empty,regression_cells=cells,
       adoption="common",cells_eligible=nrow(cells),
       support=data.frame(cluster=cells$cluster,t=cells$t,control_count=sum(a[active]==0)))
}
