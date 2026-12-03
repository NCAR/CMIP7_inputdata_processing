%%
% all data is in /glade/derecho/scratch/mvdebolskiy/popden
pdendir=(getenv("SCRATCH") + "/popden/");
lsd=dir(pdendir+"*inpu4MIPs*.nc");
% file produced by Fang Li's ncl script
fssp3=pdendir+"clmforc.Li_2025_CMIP7_SSP3CMIP6_hdm_0.5x0.5_simyr1850-2100_c250717.nc";
% CMIP6 version for comparison
fssp3c6=pdendir+"clmforc.Li_2018_SSP3_CMIP6_hdm_0.5x0.5_AVHRR_simyr1850-2100_c181205.nc";
%historical and h scenario for checking.
fhist=pdendir+"clmforc.Li_2025_CMIP7_hdm_0.5x0.5_simyr1850-2025_c251013.nc";
fpik100=pdendir+"pop-dens_input4MIPs_population_CMIP_PIK-CMIP-1-0-1_gr_1850-2025.nc";
fpikh=pdendir+"pop-dens_input4MIPs_population_ScenarioMIP_PIK-h-1-0-0_gr_2022-2100.nc";
% to get mask and frac for 0.5x0.5
fctl=pdendir+"ctl05.clm2.h0.1850-01_nc4.nc";
nci_ssp3=ncinfo(fssp3);
nci_hist=ncinfo(fhist);
nci_pik100=ncinfo(fpik100);
nci_ctl=ncinfo(fctl);
nci_pikh=ncinfo(fpikh);
pik_hdm=ncread(fpik100,'pop_dens');
piklat=ncread(fpik100,'lat');
piklon=ncread(fpik100,'lon');
hist_hdm=ncread(fhist,'hdm');
hist_lat=ncread(fhist,'lat');
hist_lon=ncread(fhist,'lon');
ssp3_hdm=ncread(fssp3,'hdm');
ssp3c6_hdm=ncread(fssp3c6,'hdm');
ctl_lat=ncread(fctl,'lat');
ctl_lon=ncread(fctl,'lon');
hist_t=ncread(fhist,'time');
pik100_t=ncread(fpik100,'time');
pikh_t=ncread(fpikh,'time');
ssp3_t=ncread(fssp3,'time');

% this is to be consistent with Fang Li's ncl script
lndmask=ncread(fctl,'landmask');
lndfrac=ncread(fctl,'landfrac');
ar1=ncread(fctl,'area');
ar(1:360,:)=ar1(361:720,:);
ar(361:720,:)=ar1(1:360,:);
clear ar1;
lndf1=lndmask.*lndfrac;
lndf=lndf1;
lndf(1:360,:)=lndf1(361:720,:);
lndf(361:720,:)=lndf1(1:360,:);
clear lndf1;


C = load('coastlines');
clat=C.coastlat;
clon=C.coastlon;
[latp,lonp]=meshgrid(piklat,piklon);

%%
years=0:(2300-1850);
t_bnds=[1+365*years;365+365*years];
t=182.5+365*years;
years=int32(years+1850);
scen_hdm=NaN*zeros([720,360,length(years)]);
scen_hdm(:,:,1:172)=pik_hdm(:,:,1:172);
scen=["h","hl","l","ln","m","ml","vl"];
ver="-1-0-0_gr_";
yrs=["2022-2100","2101-2200","2201-2300"];
d_idx={173:251,252:351,352:451};
fname="pop-dens_input4MIPs_population_ScenarioMIP_PIK-";
dsch=nci_ssp3;
dsch.Dimensions(1).Length=length(years);
dsch.Variables(1).Size=size(scen_hdm);
dsch.Variables(1).Dimensions(3).Length=length(years);
dsch.Variables(2).Size=length(t);
dsch.Variables(2).Dimensions(1).Length=length(t);
dsch.Variables(5).Size=size(t_bnds);
dsch.Variables(5).Dimensions(2).Length=length(t);
dsch.Variables(6).Size=length(years);
dsch.Variables(6).Dimensions(1).Length=length(t);
vars=["time","time_bnds","year"];
data=cell([length(dsch.Variables),1]);
for i=1:length(data)
    varname=dsch.Variables(i).Name;
    if ~ismember(varname,vars) 
        data{i}=ncread(fssp3,varname);
    end
end
data{2}=t;data{5}=t_bnds;data{6}=years;
ystart="";
yend="";
gtye=@(x) string(x(end-3:end));
gtys=@(x) string(x(1:4));

%%
wrt=true; %turn off for dryrun
plt=true; % turn off if you do not want the globals
if plt
    figure;
end
for s=1:length(scen)
    ystart="1850";
    yend="";
    scen_hdm(:,:,1:172)=pik_hdm(:,:,1:172)./lndf;
    att_txt="created by dividing by land fraction from: "+strrep(fpik100,pdendir,"");
    for i=1:length(yrs)
        ss=scen(s);
        if i>1
            ss=ss+"-ext";
        end
        fn=pdendir+fname+ss+ver+yrs(i)+".nc";
        if isfile(fn)
            scen_hdm(:,:,d_idx{i})=ncread(fn,'pop_dens')./lndf;
            if ystart == ""
                ystart=gtys(char(yrs(i)));
            end
            yend=gtye(char(yrs(i)));
            att_txt=att_txt+", "+strrep(fn,pdendir,"");
        else
            scen_hdm(:,:,d_idx{i})=NaN;
        end
    end
    data{1}=scen_hdm;
    yact=ystart+"-"+yend;
    if wrt
        fout="./hdm_input4MIPs_CMIP7_0.5x0.5_PIK-"+scen(s)+ver+yact+"_c"+string(datetime("today"),"yyyyMMdd")+".nc";
        if (isfile(fout))
            delete(fout)
        end
        ncwriteschema(fout,dsch);
        ncwriteatt(fout,'/','comment',att_txt);
        for i=1:length(dsch.Variables)
            ncwrite(fout,dsch.Variables(i).Name,data{i});
        end
    end
    if plt
        plot(years,squeeze(sum(scen_hdm.*ar/1e9,[1,2],'omitmissing')))
        hold on;
    end
end
if plt
    plot(1850:2100,squeeze(sum(ssp3_hdm.*ar/1e9,[1,2],'omitmissing')))
    plot(1850:2100,squeeze(sum(ssp3c6_hdm.*ar/1e9,[1,2],'omitmissing')))
    plot(1850:2025,squeeze(sum(pik_hdm.*ar/1e9,[1,2],'omitmissing')))
    xlabel('Year');
    ylabel("Population (bln ppl)")
    legend([scen,"ssp3c7","ssp3-c6","pik"])
end