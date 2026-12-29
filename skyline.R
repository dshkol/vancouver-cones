# Shared by 08 and 12: terrain skyline, and matching it to an annotated City photo.
suppressPackageStartupMessages(library(data.table))
# stitch terrarium z11 tiles into one matrix (web mercator)
xs<-320:328;ys<-692:700
M<-do.call(rbind,lapply(ys,function(y)do.call(cbind,lapply(xs,function(x){p<-png::readPNG(sprintf("data/tiles/%d-%d.png",x,y))*255;(p[,,1]*256+p[,,2]+p[,,3]/256)-32768}))))
n<-2^11*256
elev<-function(lon,lat){px<-(lon+180)/360*n-320*256+.5;s<-sin(lat*pi/180);py<-(.5-log((1+s)/(1-s))/(4*pi))*n-692*256+.5
 i<-floor(py);j<-floor(px);a<-py-i;b<-px-j;ok<-i>=1&j>=1&i<nrow(M)&j<ncol(M);o<-rep(NA_real_,length(lon));i<-i[ok];j<-j[ok];a<-a[ok];b<-b[ok]
 o[ok]<-(1-a)*(1-b)*M[cbind(i,j)]+(1-a)*b*M[cbind(i,j+1)]+a*(1-b)*M[cbind(i+1,j)]+a*b*M[cbind(i+1,j+1)];o}
sky<-function(lon,lat,z,az){d<-seq(6000,70000,40);sapply(az,function(A){la<-lat+d*cos(A*pi/180)/111250;lo<-lon+d*sin(A*pi/180)/(111320*cos((lat+la)/2*pi/180));e<-elev(lo,la);max((e-z-d^2/(2*6371000)*(1-.13))/d,na.rm=TRUE)})}
az<-function(o,p){dx<-(p[1]-o[1])*cos(mean(c(o[2],p[2]))*pi/180);atan2(dx,p[2]-o[2])*180/pi}
# x: image; o: viewpoint lon/lat; z: eye height; aw, ae: azimuths of the side edges drawn at
# columns x1, x2; L: rows of the lower lines (named by cone); w0: search window
# (first row, first column, last column); shift: largest sideways nudge (px); hazy: looser blue-sky thresholds for a washed-out photo.
fit_photo<-function(x,o,z,aw,ae,x1,x2,L,w0=NULL,det="relative",hazy=FALSE,shift=30){H<-nrow(x);W<-ncol(x)
 # solve f and centre azimuth, principal point at image centre
 h<-function(q){f<-q[1];(atan((x1-W/2)/f)-atan((x2-W/2)/f))*180/pi-(aw-ae)};f<-uniroot(h,c(300,60000))$root
 ac<-aw-atan((x1-W/2)/f)*180/pi
 if(is.null(w0))w0<-c(12,x1+4,x2-4);cols<-seq(max(6,w0[2]),min(W-5,w0[3]),by=2);A<-ac+atan((cols-W/2)/f)*180/pi;s<-sky(o[1],o[2],z,A)
 off<-f*s/cos((A-ac)*pi/180)                     # skyline rows above horizon
 r<-x[,,1];gg<-x[,,2];b<-x[,,3]
 yl<-r>.5&gg>.5&b<gg-.12
 lum<-(r+gg+b)/3;rr<-w0[1]+(1:40);med<-function(m)apply(m[rr,],2,median)
 yf<-rbind(yl[-1,],FALSE)|yl|rbind(FALSE,yl[-H,])
 sky0<-if(det=="relative")(sweep(lum,2,med(lum))> -.09&sweep(r,2,med(r))<.28)|yf else
  ((b>r+(if(hazy).03 else .10)&b>(if(hazy).78 else .45))|yl)
 top<-vapply(cols,function(cc){v<-!sky0[,cc];n<-stats::filter(as.numeric(v),rep(1/9,9),sides=1);w<-which(n>=.75);w<-w[w>w0[1]];if(length(w))w[1]-7 else NA_real_},0)
 best<-NULL
 for(sx in seq(-shift,shift,2)){c2<-cols+sx;A2<-ac+atan((c2-W/2)/f)*180/pi;o2<-approx(cols,off,c2,rule=2)$y
  for(tl in seq(-.02,.02,.002)){h<-top+o2-tl*(cols-W/2);h<-h[is.finite(h)];d<-density(h,bw=1.5,n=4096);i<-which.max(d$y);n<-mean(abs(h-d$x[i])<=4);if(is.null(best)||n>best["s"])best<-c(h=d$x[i],s=n,ratio=d$y[i]/max(d$y[abs(d$x-d$x[i])>15]),tl=tl,sx=sx)}}
 sl<-100*(best["h"]-L)/f
 data.table(cone=names(L),f=round(f),horizon=best["h"],H,score=round(best["s"],3),ratio=round(best["ratio"],2),tilt=best["tl"],sx=best["sx"],slope=round(sl,3))->out;attr(out,"d")<-list(cols=cols,top=top,off=off,best=best,L=L,W=W);out}
