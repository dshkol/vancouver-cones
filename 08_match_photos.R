# Read the pre-reform cone ceilings off the City's annotated 2016-18 photos.
# For each photo: focal length from the cone's side edges (known azimuths), horizon from
# matching the terrain skyline to the photo, ceiling slope from the yellow line's row.
#
# Inputs, not committed (see README): data/photos/pNN-000.png, page images from FOI release
# 2024-113 (pdfimages -png), and data/tiles/x-y.png, AWS terrarium z11 tiles x 320-328, y 692-700.
# stitch terrarium z11 tiles into one matrix (web mercator)
xs<-320:328;ys<-692:700
M<-do.call(rbind,lapply(ys,function(y)do.call(cbind,lapply(xs,function(x){p<-png::readPNG(sprintf("data/tiles/%d-%d.png",x,y))*255;(p[,,1]*256+p[,,2]+p[,,3]/256)-32768}))))
n<-2^11*256
elev<-function(lon,lat){px<-(lon+180)/360*n-320*256+.5;s<-sin(lat*pi/180);py<-(.5-log((1+s)/(1-s))/(4*pi))*n-692*256+.5
 i<-floor(py);j<-floor(px);a<-py-i;b<-px-j;ok<-i>=1&j>=1&i<nrow(M)&j<ncol(M);o<-rep(NA_real_,length(lon));i<-i[ok];j<-j[ok];a<-a[ok];b<-b[ok]
 o[ok]<-(1-a)*(1-b)*M[cbind(i,j)]+(1-a)*b*M[cbind(i,j+1)]+a*(1-b)*M[cbind(i+1,j)]+a*b*M[cbind(i+1,j+1)];o}
sky<-function(lon,lat,z,az){d<-seq(6000,70000,40);sapply(az,function(A){la<-lat+d*cos(A*pi/180)/111250;lo<-lon+d*sin(A*pi/180)/(111320*cos((lat+la)/2*pi/180));e<-elev(lo,la);max((e-z-d^2/(2*6371000)*(1-.13))/d,na.rm=TRUE)})}
suppressPackageStartupMessages({library(sf);library(data.table)})
P<-""
g<-st_read(paste0(P,"data/history/view-cones_20240203.geojson"),quiet=TRUE);g$id<-trimws(sub("-.*","",g$name))
az<-function(o,p){dx<-(p[1]-o[1])*cos(mean(c(o[2],p[2]))*pi/180);atan2(dx,p[2]-o[2])*180/pi}
edges<-function(id){c<-unique(st_coordinates(g[g$id==id,])[,1:2]);if(grepl("^3",id)){o<-c(-123.11243625,49.24215615);k<-c[order(-c[,2])[1:2],]}else{i<-which.min(c[,2]);o<-c[i,];k<-c[-i,]};a<-apply(k,1,function(q)az(o,q));list(o=o,a=sort(a))}
# page, west edge px (cone id), east edge px (cone id), lines (cone=row)
J<-list(
 list(3,"3.2.1",245,"3.2.4",3197.5,124.6,c("3.2.1"=441.5,"3.2.2"=409.5,"3.2.3"=453.5,"3.2.4"=491.5,"3.1"=541.5)),
 list(41,"10",342.5,"10",961.5,NA,c("10"=357.5)),
 list(44,"20.1",409.5,"20.1",1579.5,NA,c("20.1"=529.5,"20.2"=493.5)), list(46,"21",447.5,"21",1739.5,NA,c("21"=402.5)),
 list(48,"22",217.5,"22",1896,32.37,c("22"=444.5)), list(50,"9.1",121.5,"9.1",2059.5,NA,c("9.1"=371.5)),
 list(53,"9.2.1",500,"9.2.2",2668.5,NA,c("9.2.1"=277.5,"9.2.2"=357)), list(54,"12.2",515,"12.2",781.5,NA,c("12.2"=415.5)),
 list(56,"12.1.1",313.5,"12.1.1",917.5,NA,c("12.1.1"=588.5)), list(58,"12.1.2",325.5,"12.1.2",967.5,NA,c("12.1.2"=501)),
 list(60,"12.1.3",524,"12.1.3",827.5,NA,c("12.1.3"=493.5)), list(63,"A",434,"A",863,NA,c("A"=299.5)),
 list(65,"B1",466,"B1",829.5,NA,c("B1"=512.5)), list(66,"B2",576,"B2",721,NA,c("B2"=381.5)), list(68,"C1",523.5,"C1",830,NA,c("C1"=501.5)),
 list(70,"C2.1",463.5,"C2.2",817,NA,c("C2.1"=263.5,"C2.2"=327.5)), list(72,"D",495,"D",841.5,NA,c("D"=449.5)),
 list(74,"E1",142.5,"E1",1148.5,NA,c("E1"=312.5)), list(75,"E2.1",290,"E2.1",1831.5,NA,c("E2.1"=402.5)),
 list(76,"E2.2",625.5,"E2.2",1665.5,NA,c("E2.2"=388.5)), list(77,"F1.1",270,"F1.3",1076.5,28.85,c("F1.1"=274.5,"F1.2"=259.5,"F1.3"=327.5)),
 list(78,"G1.1",233.5,"G1.2",1883,5,c("G1.1"=413.5,"G1.2"=357.5)), list(80,"J1.1",67.5,"J1.2",2103.5,7,c("J1.1"=281.5,"J1.2"=308)))
truth<-c("3.2.1"=.419,"3.2.3"=.051,"3.1"=-1.94,"F1.1"=6.667,"F1.2"=6.949,"F1.3"=5.407,"G1.1"=4.071,"G1.2"=5.384,"J1.1"=5.952)
WN<-list('44'=c(300,420,1560),'54'=c(300,520,775),'56'=c(420,320,910),'58'=c(380,330,960),'77'=c(90,276,716),'68'=c(400,528,826),'72'=c(400,500,836))
Z<-fread("data/viewpoint_heights.csv",colClasses=list(character="cone"))
one<-function(j,det){e1<-edges(j[[2]]);e2<-edges(j[[4]]);o<-e1$o;aw<-e1$a[1];ae<-e2$a[2];z<-if(grepl('^3',j[[2]]))124.6 else Z[cone==j[[2]],z0]
 x<-png::readPNG(sprintf("data/photos/p%02d-000.png",j[[1]]));H<-nrow(x);W<-ncol(x);x1<-j[[3]];x2<-j[[5]]
 # solve f and centre azimuth, principal point at image centre
 h<-function(q){f<-q[1];(atan((x1-W/2)/f)-atan((x2-W/2)/f))*180/pi-(aw-ae)};f<-uniroot(h,c(300,60000))$root
 ac<-aw-atan((x1-W/2)/f)*180/pi
 w0<-WN[[as.character(j[[1]])]];if(is.null(w0))w0<-c(12,x1+4,x2-4);cols<-seq(max(6,w0[2]),min(W-5,w0[3]),by=2);A<-ac+atan((cols-W/2)/f)*180/pi;s<-sky(o[1],o[2],z,A)
 off<-f*s/cos((A-ac)*pi/180)                     # skyline rows above horizon
 r<-x[,,1];gg<-x[,,2];b<-x[,,3]
 yl<-r>.5&gg>.5&b<gg-.12
 lum<-(r+gg+b)/3;rr<-w0[1]+(1:40);med<-function(m)apply(m[rr,],2,median)
 yf<-rbind(yl[-1,],FALSE)|yl|rbind(FALSE,yl[-H,])
 sky0<-if(det=="relative")(sweep(lum,2,med(lum))> -.09&sweep(r,2,med(r))<.28)|yf else
  ((b>r+(if(j[[1]]==44).03 else .10)&b>(if(j[[1]]==44).78 else .45))|yl)
 top<-vapply(cols,function(cc){v<-!sky0[,cc];n<-stats::filter(as.numeric(v),rep(1/9,9),sides=1);w<-which(n>=.75);w<-w[w>w0[1]];if(length(w))w[1]-7 else NA_real_},0)
 best<-NULL
 for(sx in seq(-30,30,2)){c2<-cols+sx;A2<-ac+atan((c2-W/2)/f)*180/pi;o2<-approx(cols,off,c2,rule=2)$y
  for(tl in seq(-.02,.02,.002)){h<-top+o2-tl*(cols-W/2);h<-h[is.finite(h)];d<-density(h,bw=1.5,n=4096);i<-which.max(d$y);n<-mean(abs(h-d$x[i])<=4);if(is.null(best)||n>best["s"])best<-c(h=d$x[i],s=n,ratio=d$y[i]/max(d$y[abs(d$x-d$x[i])>15]),tl=tl,sx=sx)}}
 L<-j[[7]];sl<-100*(best["h"]-L)/f
 data.table(page=j[[1]],cone=names(L),f=round(f),horizon=best["h"],H,score=round(best["s"],3),ratio=round(best["ratio"],2),tilt=best["tl"],sx=best["sx"],slope=round(sl,3),truth=truth[names(L)])->out;attr(out,"d")<-list(cols=cols,top=top,off=off,best=best,L=L,W=W);out}
# Two sky detectors. Keep the one with the sharper peak, rejecting fits at the shift bound.
K<-CJ(i=seq_along(J),det=c("blue","relative"))
Q<-parallel::mcmapply(function(i,det)one(J[[i]],det)[,detector:=det],K$i,K$det,SIMPLIFY=FALSE,mc.cores=6)
R<-rbindlist(Q,fill=TRUE);R[,ok:=abs(sx)<30]
R<-R[order(cone,-ok,-ratio)][,alt_slope:=slope[2],by=cone][!duplicated(cone)]
print(R[,.(page,cone,detector,score,ratio,slope,alt_slope,official=truth)],nrows=50)
fwrite(R[,.(cone,page,detector,score,ratio,slope_pct=slope,alt_slope_pct=alt_slope)],"data/photo_slopes.csv")
