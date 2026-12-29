function obsdiag_tc(identhwrf,identn,identinittimesunique)
% SDD addition (obs-space diagnostics): per-TC data part and plots (so far: plot 2, observation status bars; plot 3, sawtooth; plot 4, histogram; plot 5, maps; plot 6, profiles; plot 7, RP grid; plot 8, experiment comparison).
% Run from the GROOT-H folder: reads the namelist from startverif.mat, like runverif_convsing.m line 94.
% identhwrf, identn, identinittimesunique: the storm's, as in runverif.m (e.g., 'melissa13l', 'MELISSA13L25').
% For each cycle (identloop), experiment (j) and namelist entry (filetype), reads the full readjedidiag
% and keeps obs of the entry's type with final QC 0, 1 or 19. Saves
% RESULTS/<identfold>VERIFICATION/OBSDIAG/<STORM><YY>_obsdiag.mat (never in VERIFICATION/OBS/) with:
%   obsdiagall{j}{filetype} - single, one row per ob, columns:
%       1 type  2 lat  3 lon (-180..180)  4 pressure (hPa)  5 time (h from cycle)  6 final QC flag
%       7 O-B  8 O-A  9 final error   (u for winds)
%      10 O-B  11 O-A  12 final error (v for winds; NaN for other variables)
%      13 distance from GROOT's moving center (km)  14 azimuth (deg, 0-360)  15 cycle (row of identinittimesunique)
%      16 wind speed O-B  17 wind speed O-A (m/s; NaN for other variables)
%      18 observation value (u for winds)  19 observation value (v for winds; NaN for other variables)
%      20 observation wind speed (m/s; NaN for other variables)
%   Units: specificHumidity g/kg, stationPressure hPa, everything else as in the file.
%   obsdiagqc{j}{filetype}  - counts by every final QC flag: [cycle flag count], one row per flag found
%   obsdiagfile{j}(identloop,filetype) - 1 file found, 0 no file (a found file with 0 obs has no rows in obsdiagqc)
%   obsdiagvar{filetype}    - the entry's variable (windEastward for winds; '' if no file was found)
%   obsdiagcenter(identloop,:) - storm center from TCVitals at the cycle time [lon (-180..180) lat], for the maps
%   obsdiagmatch{j}{filetype} - logical, one row per ob: (:,1) matched across all runs with final QC 0 or 1 in each; (:,2) matched with final QC 0, 1 or 19 in each; exact-copy duplicates kept, conflicting ones dropped
%   and, for the stale-file check: identexpshort, the namelist obs arrays (identconvobstype, identconvobssubtype,
%   identsubtypekeep, identconvid_filename, identconvobscolors, identconvobslegend), identinittimesunique
% Plots, in GROOT's TRACKINT folder (runverif.m line 139; identremovename and ident from
% indivparams.mat, saved by runverif.m line 49):
%   plot 2: <identn>_convstatus_<exp>_<legend>.eps - % of obs in the diag by final QC status, bars = cycles (always made, like reconcontr)
%   plot 3: <identn>_convsawtooth_<legend>.eps - per cycle O-B -> O-A RMS and bias, all runs on one figure, N below (always made)
%   plot 4: <identn>_convhist_<exp>_<legend>.eps - O-B vs O-A histogram of ASM obs, all cycles (always made);
%           <identn>_convhist_<cycle>_<exp>_<legend>.eps - one per cycle with ASM obs (identgraphicsobsdiag=1 only)
%   plot 5: <identn>_convmap_<cycle>_<exp>_<legend>.eps - OBS, O-B and O-A maps, one per cycle with ASM obs (identgraphicsobsdiag=1 only)
%   plot 6: <identn>_convprofrms_ASM_<legend>.eps, _convprofrms_Matched_, _convprofbias_ASM_ and _convprofbias_Matched_ - O-B and O-A RMS and bias by 50 hPa layer, all runs (always made; skipped for single-level types)
%   plot 7: <identn>_convrpgrid_<exp>_<legend>.eps - O-B RMS % skill over the reference by 50 hPa layer x distance bin, matched obs, one per experiment (always made)
%   plot 8: <identn>_convexpcomprms_<legend>.eps and _convexpcompbias_ - O-B and O-A RMS and bias of ASM, Matched and Matched + REJ obs, all runs (always made)
%   identgraphicsobsdiag=1 is only for the per-cycle figures (plots 4 and 5)
% Vocabulary on every figure: ASM (QC 0), MON (QC 1), REJ with its reason (plot 2's legend), Matched (comparison sample).
% Per-run samples (plots 3, 4, 5; ASM in plots 6 and 8): QC 0 only, in every run (no denial exception); a run with no QC 0 obs of a type
% shows "N=0" (plots 3, 6) or N 0 (plot 8) and has no figure in plots 4 and 5. Matched and Matched + REJ compare runs (QC 0/1 and 0/1/19 in every run).
% Titles: "<legend> (<file id>) <statistic>" (e.g., "Q-UAS (138q) O-B RMS Skill"); the file id is the type-and-variable tail of the
% entry's identconvid_filename (obsdiagid). Header line 1: title left, experiment (if one) right; line 2: cycles (or INIT on per-cycle figures) left in 10 pt, TC right in 14 pt (as GROOT's statistics package).
% Winds: "Wind Speed" (plots 4, 5) or "u/v" (plots 3, 6, 7, 8: u and v pooled) in the title; axis labels are the same for every variable.
% Distance and azimuth: GROOT's method (runverif_convsing.m lines 60-92 and 122-131): TCvitals center
% moved to each ob's time with the storm motion, rounded to 0.1 deg, then distancegroot.

load('startverif.mat','identgroot','identout','identfold','identexpshort','identexpcolors','identeps','identdasystem','identconvobstype','identconvobssubtype','identsubtypekeep','identconvid_filename','identconvobscolors','identconvobslegend');
tmp=who('-file','startverif.mat');if any(strcmp(tmp,'identgraphicsobsdiag'));load('startverif.mat','identgraphicsobsdiag');else;identgraphicsobsdiag=0;end % cycle-by-cycle plots; old namelists have no flag
if any(strcmp(tmp,'identexpsigimpshort'));load('startverif.mat','identexpsigimpshort');else;identexpsigimpshort=identexpshort{1};end % reference run for % skill (GROOT's baseline)
if exist('identdasystem','var')==0;identdasystem='gsi';end
if strcmp(identdasystem,'jedi')==0;error('obs-space diagnostics need JEDI diags');end
identqckeep=[0 1 19]; % ASM, MON, gross check

for j=1:size(identexpshort,1)
    tmp=dir([identgroot,'obsall/',identexpshort{j},'/*.nc4']);
    if isempty(tmp)==1;error(['obsdiag_tc: no .nc4 files in ',identgroot,'obsall/',identexpshort{j},'/']);end
    for filetype=1:size(identconvid_filename,1)
        obsdiagall{j}{filetype}=zeros(0,20,'single');
        obsdiagqc{j}{filetype}=zeros(0,3);
    end
    obsdiagfile{j}=zeros(size(identinittimesunique,1),size(identconvid_filename,1));
end
for filetype=1:size(identconvid_filename,1);obsdiagvar{filetype}='';end
for filetype=1:size(identconvid_filename,1) % file id for the titles: the type-and-variable tail of the entry's file name (e.g., 136t, 236, 993); the type number if the name has no such tail
    tmpfid=identconvid_filename{filetype};tmpk=strfind(tmpfid,'_');if isempty(tmpk)==0;tmpfid=tmpfid(tmpk(end)+1:end);end
    if isempty(regexp(tmpfid,'^\d+[a-zA-Z]*$','once'));tmpfid=num2str(identconvobstype(filetype));end
    obsdiagid{filetype}=tmpfid;
end
obsdiagcenter=NaN(size(identinittimesunique,1),2);

for identloop=1:size(identinittimesunique,1)
    %% Get the TC VITALS (as runverif_convsing.m lines 60-92, HAFS)
    identbasin={identhwrf};
    for i=1
        filename = [identgroot,'tcvitals/',identbasin{i},'.',identinittimesunique(identloop,:),'.storm_vit'];delimiter = ' ';formatSpec = '%10s%4s%4s%[^\n\r]';fileID = fopen(filename,'r');dataArray = textscan(fileID, formatSpec, 'Delimiter', '', 'WhiteSpace', '', 'TextType', 'string',  'ReturnOnError', false);fclose(fileID);tcvit_id=dataArray{2};tcvit_id=tcvit_id{:};tcvit_id=tcvit_id(2:4);filename = [identgroot,'tcvitals/',tcvit_id,'.',identinittimesunique(identloop,:),'.storm_vit'];
        delimiter = ' ';
        formatSpec = '%3s%5s%5s%14s%5s%5s%6s%4s%4s%5s%5s%5s%3s%4s%5s%5s%5s%5s%2s%5s%5s%5s%5s%3s%5s%6s%5s%5s%5s%s%[^\n\r]';
        fileID = fopen(filename,'r');
        dataArray = textscan(fileID, formatSpec, 'Delimiter', '', 'WhiteSpace', '', 'TextType', 'string',  'ReturnOnError', false);
        fclose(fileID);
        tcv_lat=dataArray{6};
        tcv_lat=tcv_lat{1};
        STMLAT(i)=str2num(tcv_lat(1:end-1))/10;
        tcv_lon=dataArray{7};
        tcv_lon=tcv_lon{1};
        tcv_lonew(i)=tcv_lon(end);
        tcv_lon=str2num(tcv_lon(1:end-1))/10;
        if strcmp(tcv_lonew(i),'W')==1
            STMLON(i)=360-tcv_lon;
        else
            STMLON(i)=tcv_lon;
        end
        tcv_dir=dataArray{8};
        tcv_dir=str2num(tcv_dir{1});
        tcv_spd=dataArray{9};
        tcv_spd=str2num(tcv_spd{1})/10;
        DXDT=tcv_spd.*sin(tcv_dir*pi/180).*3.6;
        DDXDT(i) = -1.*DXDT./(111.*cos(STMLAT(i)*pi/180));
        DYDT=tcv_spd.*cos(tcv_dir*pi/180).*3.6;
        DDYDT(i)=DYDT./111;
        if strcmp(tcv_lonew(i),'W')==1
            RLON(i)=360 - STMLON(i); %% puts it back to what it was (no neg for W)
        else
            RLON(i)=tcv_lon; %% keeps it what it was - valid for 0-360 and -180-180
        end
    end
    if strcmp(tcv_lonew(1),'W')==1;obsdiagcenter(identloop,:)=[-1*RLON(1) STMLAT(1)];else;obsdiagcenter(identloop,:)=[RLON(1) STMLAT(1)];end % storm center for the maps (lon -180..180, lat), as runverif_convsing.m line 138
    %% Read each experiment and namelist entry
    for j=1:size(identexpshort,1)
        for filetype=1:size(identconvid_filename,1)
            tmp=dir([identgroot,'obsall/',identexpshort{j},'/',identhwrf,'*',identconvid_filename{filetype},'*',identinittimesunique(identloop,:),'*']);
            if isempty(tmp)==1;continue;end % no file
            if size(tmp,1)>1;error(['obsdiag_tc: more than one file for ',identconvid_filename{filetype},' at ',identinittimesunique(identloop,:)]);end
            obsdiagfile{j}(identloop,filetype)=1;
            filename=[identgroot,'obsall/',identexpshort{j},'/',tmp.name];
            [t00,st00,lat00,lon00,pres00,dhr00,inc00,qc00,ov00,omb00,oma00,err00,var00]=readjedidiag(filename,identinittimesunique(identloop,:));
            if isempty(obsdiagvar{filetype})==1;obsdiagvar{filetype}=var00;elseif strcmp(obsdiagvar{filetype},var00)==0;error(['obsdiag_tc: ',filename,' holds ',var00,', not ',obsdiagvar{filetype}]);end
            st00=st00.*identsubtypekeep(filetype);
            drope=ismember(t00,identconvobstype(filetype)) & ismember(st00,identconvobssubtype(filetype)); % as runverif_convsing.m line 114
            % Counts by every final QC flag
            if any(drope)
                [a,~,c]=unique(qc00(drope));
                obsdiagqc{j}{filetype}=[obsdiagqc{j}{filetype};repmat(identloop,size(a,1),1) double(a) accumarray(c,1)];
            end
            % Keep QC 0, 1 and 19
            keep=drope & ismember(qc00,identqckeep);
            droplat=lat00(keep);
            lon00=lon00(keep);lon00(lon00>=180)=lon00(lon00>=180)-360;droplon=-1.*lon00; % as runverif_convsing.m line 114
            dropdhr=dhr00(keep);
            % Distance and azimuth from GROOT's moving center (runverif_convsing.m lines 123-130)
            xtob=round((RLON(1)+dropdhr.*DDXDT(1))*10)/10;
            ytob=round((STMLAT(1)+dropdhr.*DDYDT(1))*10)/10;
            if strcmp(tcv_lonew(1),'W')==1
                [droptmp,dropan]=distancegroot(ytob,-1*xtob,droplat,-1*droplon);
            else
                [droptmp,dropan]=distancegroot(ytob,xtob,droplat,droplon);
            end
            dropaz=abs(111.11.*droptmp);
            dropan=mod(dropan,360); % distancegroot returns azimuth+360
            % O-B, O-A and error: u (or the only variable) in columns 7-9, v in 10-12; wind speed O-B and O-A in 16-17; obs value in 18-20
            ov00=ov00(keep,:);omb00=omb00(keep,:);oma00=oma00(keep,:);err00=err00(keep,:);
            if strcmp(var00,'specificHumidity')==1;ov00=ov00.*1000;omb00=omb00.*1000;oma00=oma00.*1000;err00=err00.*1000;end % kg/kg -> g/kg
            if strcmp(var00,'stationPressure')==1;ov00=ov00./100;omb00=omb00./100;oma00=oma00./100;err00=err00./100;end   % Pa -> hPa
            ombv=NaN(sum(keep),3,'single');spd=NaN(sum(keep),2,'single');obsv=[ov00(:,1) NaN(sum(keep),2,'single')];
            if size(omb00,2)==2
                ombv=[omb00(:,2) oma00(:,2) err00(:,2)];
                spd=[sqrt(ov00(:,1).^2+ov00(:,2).^2)-sqrt((ov00(:,1)-omb00(:,1)).^2+(ov00(:,2)-omb00(:,2)).^2) sqrt(ov00(:,1).^2+ov00(:,2).^2)-sqrt((ov00(:,1)-oma00(:,1)).^2+(ov00(:,2)-oma00(:,2)).^2)]; % |obs| - |background|, |obs| - |analysis|
                obsv=[ov00(:,1) ov00(:,2) sqrt(ov00(:,1).^2+ov00(:,2).^2)];
            end
            tmpdrops=[single(t00(keep)) single(droplat) single(lon00) single(pres00(keep)) single(dropdhr) single(qc00(keep)) omb00(:,1) oma00(:,1) err00(:,1) ombv single(dropaz) single(dropan) repmat(single(identloop),sum(keep),1) spd obsv];
            obsdiagall{j}{filetype}=[obsdiagall{j}{filetype};tmpdrops];
            clear t00 st00 lat00 lon00 pres00 dhr00 inc00 qc00 ov00 omb00 oma00 err00 var00 drope keep droplat droplon dropdhr xtob ytob droptmp dropan dropaz ombv spd obsv tmpdrops
        end
    end
end

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Matched Obs Across Runs: (type, lat, lon, time, pressure) in every run (spec Section 5) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for obsmatch=1
    % obsdiagmatch{j}{filetype}(:,1): matched, final QC 0 or 1 in every run (plots 6-8); (:,2): matched, final QC 0, 1 or 19 in every run (plot 8, Matched + REJ)
    % Matching is across all runs in the namelist (plots 6, 7 and 8); only cycles with a file in every run are used (cycles dropped printed)
    % Keys rounded to lat/lon 1e-4 deg, time 1 s, pressure 0.1 hPa; a missing value (e.g. no pressure for a single-level type) is a key value of its own, since intersect never matches NaN
    % Duplicate keys (decided Dec 20): an exact-copy group (every row with the key has the same QC flag, observation value and O-B, O-B within 1e-6) with the same number of copies in every run
    % is kept and its copies match in order; any other duplicate key (copies that differ, or a copy count that differs between runs) is dropped from every run and counted
    for j=1:size(identexpshort,1)
        for filetype=1:size(identconvid_filename,1)
            obsdiagmatch{j}{filetype}=false(size(obsdiagall{j}{filetype},1),2);
        end
    end
    for filetype=1:size(identconvid_filename,1)
        tmpfile=zeros(size(identinittimesunique,1),size(identexpshort,1));
        for j=1:size(identexpshort,1);tmpfile(:,j)=obsdiagfile{j}(:,filetype);end
        fprintf('obsdiag matching %s (%d): %d cycles with a file in every run, %d dropped (file in some runs only)\n',identconvobslegend{filetype},identconvobstype(filetype),sum(all(tmpfile,2)),sum(any(tmpfile,2) & ~all(tmpfile,2)));
        for j=1:size(identexpshort,1)
            if isempty(obsdiagall{j}{filetype});fprintf('  type %s (%d) absent in run %s\n',identconvobslegend{filetype},identconvobstype(filetype),identexpshort{j});end
        end
        for identloop=find(all(tmpfile,2))'
            clear tmprows tmpkey tmpu tmpcnt tmpexact tmpdrop
            for j=1:size(identexpshort,1)
                d=double(obsdiagall{j}{filetype});
                tmprows{j}=find(d(:,15)==identloop);
                tmpkey{j}=[d(tmprows{j},1) round(d(tmprows{j},2)*1e4) round(d(tmprows{j},3)*1e4) round(d(tmprows{j},5)*3600) round(d(tmprows{j},4)*10)];
                tmpkey{j}(isnan(tmpkey{j}))=-999999;
                [tmpu{j},~,ic]=unique(tmpkey{j},'rows');
                tmpcnt{j}=zeros(size(tmpu{j},1),1);if isempty(ic)==0;tmpcnt{j}=accumarray(ic,1);end
                tmpexact{j}=true(size(tmpu{j},1),1);
                for g=find(tmpcnt{j}>1)' % rows sharing a key: same QC flag and observation value (u and v for winds), O-B within 1e-6
                    tmpqv=d(tmprows{j}(ic==g),[6 18 19]);tmpob=d(tmprows{j}(ic==g),[7 10]);
                    tmpexact{j}(g)=isequaln(tmpqv,repmat(tmpqv(1,:),size(tmpqv,1),1)) && all(all(abs(tmpob-tmpob(1,:))<=1e-6 | (isnan(tmpob) & isnan(repmat(tmpob(1,:),size(tmpob,1),1)))));
                end
            end
            % duplicate keys in any run: kept only if an exact-copy group with the same number of copies in every run
            tmpdupkey=zeros(0,5);
            for j=1:size(identexpshort,1);tmpdupkey=[tmpdupkey;tmpu{j}(tmpcnt{j}>1,:)];end
            tmpdupkey=unique(tmpdupkey,'rows');
            tmpbad=false(size(tmpdupkey,1),1);
            for j=1:size(identexpshort,1)
                [tf,loc]=ismember(tmpdupkey,tmpu{j},'rows');
                c=zeros(size(tf));c(tf)=tmpcnt{j}(loc(tf));e=false(size(tf));e(tf)=tmpexact{j}(loc(tf));
                if j==1;c1=c;end
                tmpbad=tmpbad | ~e | c~=c1;
            end
            for j=1:size(identexpshort,1);tmpdrop{j}=ismember(tmpkey{j},tmpdupkey(tmpbad,:),'rows');end
            for tmpsample=1:2
                if tmpsample==1;tmpqc=[0 1];else;tmpqc=[0 1 19];end
                for j=1:size(identexpshort,1)
                    tmpok=~tmpdrop{j} & ismember(obsdiagall{j}{filetype}(tmprows{j},6),tmpqc);
                    if j==1;tmpcommon=unique(tmpkey{j}(tmpok,:),'rows');else;tmpcommon=intersect(tmpcommon,tmpkey{j}(tmpok,:),'rows');end
                end
                for j=1:size(identexpshort,1)
                    tmpok=~tmpdrop{j} & ismember(obsdiagall{j}{filetype}(tmprows{j},6),tmpqc);
                    obsdiagmatch{j}{filetype}(tmprows{j},tmpsample)=tmpok & ismember(tmpkey{j},tmpcommon,'rows'); % kept copies share a key, so all copies match (same count in every run, in row order)
                end
            end
            tmpphrase='';
            for j=1:size(identexpshort,1);tmpphrase=[tmpphrase,' ',identexpshort{j},' ',num2str(sum(tmpdrop{j}))];end
            fprintf('  %s: Matched %d, Matched + REJ %d; exact copies kept %d; conflicting duplicates dropped:%s\n',identinittimesunique(identloop,:),sum(obsdiagmatch{1}{filetype}(tmprows{1},1)),sum(obsdiagmatch{1}{filetype}(tmprows{1},2)),sum(ismember(tmpkey{1},tmpdupkey(~tmpbad,:),'rows')),tmpphrase);
        end
    end
end

%% Save (own folder: runverif_convcomp.m loads every *<year>_*.mat in VERIFICATION/OBS/)
if ~exist([identout,'RESULTS/',identfold,'VERIFICATION/OBSDIAG/'], 'dir')
    mkdir([identout,'RESULTS/',identfold,'VERIFICATION/OBSDIAG/']);
end
save([identout,'RESULTS/',identfold,'VERIFICATION/OBSDIAG/',upper(identhwrf),identn(end-1:end),'_obsdiag.mat'],'obsdiagall','obsdiagqc','obsdiagfile','obsdiagvar','obsdiagcenter','obsdiagmatch','identexpshort','identconvobstype','identconvobssubtype','identsubtypekeep','identconvid_filename','identconvobscolors','identconvobslegend','identinittimesunique','-v7.3')
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 2: Observation Status Bars (bars = cycles) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot2=1
    load('indivparams.mat','identremovename','ident');
    identtrackint=[identout,'RESULTS/',identfold,'VERIFICATION/',identremovename,'/',ident(1:2),'/',identn,'/TRACKINT']; % as runverif.m line 139
    if ~exist(identtrackint,'dir');mkdir(identtrackint);end
    identstatusflag=[0 1 16 19 12]; % ASM, MON, REJ: thinned, REJ: gross check, REJ: out of bounds or domain (UFO QCflags.h); any other flag is REJ: other
    identstatusname={'ASM','MON','REJ: thinned','REJ: gross','REJ: OOB \mid domain','REJ: other'};
    identstatuscolors=[33 94 33;91 169 214;242 197 162;224 125 59;176 60 46;110 42 31]/255; % ASM green, MON blue, REJ in one warm color family
    identrejcolor=mean(identstatuscolors(4:6,:),1); % REJ % at the bar end: one mid red blended from the REJ colors
    for j=1:size(identexpshort,1)
        for filetype=1:size(identconvid_filename,1)
            q=obsdiagqc{j}{filetype};
            obsstatus=zeros(size(identinittimesunique,1),6);
            for identloop=1:size(identinittimesunique,1)
                for k=1:5
                    obsstatus(identloop,k)=sum(q(q(:,1)==identloop & q(:,2)==identstatusflag(k),3));
                end
                obsstatus(identloop,6)=sum(q(q(:,1)==identloop & ~ismember(q(:,2),identstatusflag),3));
            end
            nobs=sum(obsstatus,2);
            pctstatus=100.*obsstatus./repmat(max(nobs,1),1,6);
            otherflags=unique(q(~ismember(q(:,2),identstatusflag),2))';
            legendstatus=identstatusname;if isempty(otherflags)==0;legendstatus{6}=['REJ: other (',strjoin(cellstr(num2str(otherflags')),', '),')'];end
            set(0,'defaultfigurecolor',[1 1 1]) % figure background color
            hfig=figure;
            set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
            ax1=subplot(3,4,[1:8]);
            b=barh(1:size(pctstatus,1),pctstatus,'stacked','FaceColor','flat'); % stacks values in each row together (bar positions given, so one row is stacked too)
            for i=1:6
                b(i).CData=identstatuscolors(i,:);
            end
            xlabel('Percent of Observations in Diag (%)','fontsize',14)
            ylabel('Cycle Initialization Time','fontsize',14)
            set(gca,'fontsize',14)
            box on
            hold on
            xstart=1;
            ylim([xstart-1 size(identinittimesunique,1)+1]) % half a bar of padding above the first bar and below the last
            if size(identinittimesunique,1)>50
                set(gca,'ytick',1:4:size(identinittimesunique,1)) % ticks stop at the last cycle (the padded axis reaches n+1)
                set(gca,'yticklabel',identinittimesunique(1:4:end,:))
            elseif size(identinittimesunique,1)<=2 % 1 or 2 cycles: label each one
                set(gca,'ytick',1:size(identinittimesunique,1))
                set(gca,'yticklabel',identinittimesunique)
            else
                set(gca,'ytick',1:2:size(identinittimesunique,1)) % ticks stop at the last cycle (the padded axis reaches n+1)
                set(gca,'yticklabel',identinittimesunique(1:2:end,:))
            end
            set(gca,'xtick',0:10:100)
            xlim([0 101]) % reset at the end to just past the widest bar-end label
            % Bar-end labels, one line: N=... | % ASM / MON / REJ, each % in its group's color; "0 obs" and "no file"
            hlab=gobjects(0);
            for identloop=1:size(identinittimesunique,1)
                if obsdiagfile{j}(identloop,filetype)==0
                    hlab(end+1)=text(1,identloop,'no file','HorizontalAlignment','left','VerticalAlignment','middle','fontsize',10,'fontangle','italic','color',[.35 .35 .35]);
                elseif nobs(identloop)==0
                    hlab(end+1)=text(1,identloop,'0 obs','HorizontalAlignment','left','VerticalAlignment','middle','fontsize',10,'fontangle','italic','color',[.35 .35 .35]);
                else
                    pctgroup=round([pctstatus(identloop,1) pctstatus(identloop,2) sum(pctstatus(identloop,3:6))]);
                    hlab(end+1)=text(101,identloop,['N=',num2str(nobs(identloop)),' \mid \color[rgb]{',num2str(identstatuscolors(1,:),'%.3f,%.3f,%.3f'),'}',num2str(pctgroup(1)),'\color{black} / \color[rgb]{',num2str(identstatuscolors(2,:),'%.3f,%.3f,%.3f'),'}',num2str(pctgroup(2)),'\color{black} / \color[rgb]{',num2str(identrejcolor,'%.3f,%.3f,%.3f'),'}',num2str(pctgroup(3))],'HorizontalAlignment','left','VerticalAlignment','middle','fontsize',10,'color','k','interpreter','tex');
                end
            end
            set(gcf, 'InvertHardcopy', 'off')
            set(gcf,'Units','inches');
            screenposition = get(gcf,'Position');
            set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
            set(gcf, 'InvertHardcopy', 'off')
            set(gca,'TickLength',[0 0])
            htc=text(1,1.039,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized');
            h1=text(0,1.073,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') Observation Status}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized');
            tmpuv = sum(nobs>0);
            tmpphrase=[num2str(tmpuv),'/',num2str(size(identinittimesunique,1))];
            h2=text(0,1.039,['\textbf{CYCLES: ',tmpphrase,' $\mid$ N=',num2str(sum(nobs)),'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
            set(gca,'Color',[.9 .9 .9])
            axis ij
            ax=gca;
            ax.XGrid='on';
            ax.GridAlpha=0.35;
            box on
            set(ax, 'Layer', 'bottom')
            ax.LineWidth=1;
            pos=get(gca,'Position');
            set(gca,'position',[pos(1)+.01 pos(2)-.33 pos(3) pos(4)+.34])
            set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, .9, 0.96]); % maximize figure window
            % Legend: horizontal, below the x-axis label (one row if it fits, else two rows of three); the axes bottom moves up to make room, the top (and header) stay put
            lh=legend(b,legendstatus,'Orientation','horizontal','NumColumns',6);
            lh.FontSize=10;lh.ItemTokenSize=[10 10];lh.Units='normalized';
            pos=get(gca,'Position');
            if lh.Position(3)>pos(3);lh.NumColumns=3;end
            lp=lh.Position;
            xl=get(gca,'XLabel');xl.Units='normalized';tmplab=-xl.Extent(2)*pos(4); % depth of the tick and x-axis labels below the axes (figure units)
            tmpbot=.01+lp(4)+.01+tmplab; % axes bottom that leaves room for the legend
            if tmpbot>pos(2);set(gca,'position',[pos(1) tmpbot pos(3) pos(4)-(tmpbot-pos(2))]);pos=get(gca,'Position');end
            lh.Position=[pos(1)+(pos(3)-lp(3))/2 pos(2)-tmplab-.01-lp(4) lp(3) lp(4)];
            % x-axis: end just past the widest bar-end label (label widths are fixed in points, so solve xmax = start + width fraction*xmax + 1% pad)
            tmpx=101;
            for i=1:numel(hlab)
                tmpe=get(hlab(i),'Extent');tmpp=get(hlab(i),'Position');
                tmpx=max(tmpx,tmpp(1)/(1-tmpe(3)/diff(xlim)-.01));
            end
            xlim([0 tmpx])
            % Experiment top right on header line 1, above the TC; checks once the axes have their final size (text widths are fixed in points)
            drawnow;hexp=text(1,1.073,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized');
            % Title: if it runs into the experiment name, its font steps down from 14 pt by half points until it clears, not below 10 pt
            e1=get(h1,'Extent');e3=get(hexp,'Extent');tmpfs=14;while e1(1)+e1(3)>e3(1)-.01 && tmpfs>10;tmpfs=tmpfs-.5;set(h1,'fontsize',tmpfs);e1=get(h1,'Extent');end
            if tmpfs<14;fprintf('obsdiag plot 2: %s %s: title shrunk to %.1f pt to clear the experiment name\n',identconvobslegend{filetype},identexpshort{j},tmpfs);end
            if e1(1)+e1(3)>e3(1)-.01;fprintf('obsdiag plot 2 warning: %s %s: the title runs into the experiment name\n',identconvobslegend{filetype},identexpshort{j});end
            if pos(1)+(e1(1)+e1(3))*pos(3)>1;fprintf('obsdiag plot 2 warning: %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},identexpshort{j});end
            e2=get(h2,'Extent');etc=get(htc,'Extent');if e2(1)+e2(3)>etc(1)-.01;fprintf('obsdiag plot 2 warning: %s %s: the TC name runs into header line 2\n',identconvobslegend{filetype},identexpshort{j});end
            axes(ax1);ht=text(1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
            filename=[identtrackint,'/',identn,'_convstatus_',identexpshort{j},'_',erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
            close all
        end
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 3: Sawtooth, O-B -> O-A per cycle, all runs on one figure %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot3=1
    for filetype=1:size(identconvid_filename,1)
        % Units (Section 4 of the spec): converted before storing for specificHumidity and stationPressure
        if strcmp(obsdiagvar{filetype},'airTemperature');tmpunits='K';
        elseif strcmp(obsdiagvar{filetype},'specificHumidity');tmpunits='g/kg';
        elseif strcmp(obsdiagvar{filetype},'stationPressure');tmpunits='hPa';
        elseif strcmp(obsdiagvar{filetype},'windEastward');tmpunits='m/s';
        elseif strcmp(obsdiagvar{filetype},'radialVelocity');tmpunits='m/s';
        else;tmpunits=obsdiagvar{filetype};end
        % Per run and cycle: RMS and bias of O-B and O-A, and N; u and v pooled for winds
        % Obs used: ASM (QC 0) only, in every run; a run with none of this type (e.g., a denial run's denied type) has no line, and N=0 in the legend
        rmsob=NaN(size(identinittimesunique,1),size(identexpshort,1));rmsoa=rmsob;biasob=rmsob;biasoa=rmsob;nused=zeros(size(rmsob));
        for j=1:size(identexpshort,1)
            d=obsdiagall{j}{filetype};
            for identloop=1:size(identinittimesunique,1)
                tmpsel=d(:,15)==identloop & d(:,6)==0;
                nused(identloop,j)=sum(tmpsel);
                if nused(identloop,j)>0
                    if strcmp(obsdiagvar{filetype},'windEastward')
                        tmpob=double([d(tmpsel,7);d(tmpsel,10)]);tmpoa=double([d(tmpsel,8);d(tmpsel,11)]);
                    else
                        tmpob=double(d(tmpsel,7));tmpoa=double(d(tmpsel,8));
                    end
                    tmpok=~isnan(tmpob) & ~isnan(tmpoa);
                    rmsob(identloop,j)=sqrt(mean(tmpob(tmpok).^2));rmsoa(identloop,j)=sqrt(mean(tmpoa(tmpok).^2));
                    biasob(identloop,j)=mean(tmpob(tmpok));biasoa(identloop,j)=mean(tmpoa(tmpok));
                end
            end
        end
        set(0,'defaultfigurecolor',[1 1 1]) % figure background color
        hfig=figure;
        set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
        % Top: O-B -> O-A at the same x for each cycle (vertical drop); RMS thick, bias thin
        % Dashed line through the valid points only, solid line on top that breaks at NaNs: solid between consecutive cycles, dashed across cycles with no obs
        ax1=subplot(3,4,[1:8]);
        hold on
        plot([0 size(identinittimesunique,1)+1],[0 0],'Color',[.5 .5 .5],'linewidth',2);
        nx=1:size(identinittimesunique,1);
        xx=reshape([nx(:), nx(:)]', [], 1);
        for j=1:size(identexpshort,1)
            for tmpvar=1:2
                if tmpvar==1;tmpy=reshape([rmsob(:,j), rmsoa(:,j)]', [], 1);tmpw=3;else;tmpy=reshape([biasob(:,j), biasoa(:,j)]', [], 1);tmpw=1;end
                valid_idx=~isnan(tmpy);
                plot(xx(valid_idx),tmpy(valid_idx),'--','Color',identexpcolors(j,:),'linewidth',tmpw);
                plot(xx,tmpy,'-','Color',identexpcolors(j,:),'linewidth',tmpw);
            end
        end
        hold off
        xlim([.5 size(identinittimesunique,1)+.5])
        if size(identinittimesunique,1)>50;set(gca,'xtick',1:4:100);elseif size(identinittimesunique,1)<=2;set(gca,'xtick',1:2);else;set(gca,'xtick',1:2:100);end % 1 or 2 cycles: label each one
        set(gca,'xticklabel',[])
        ylabel(['Innovation (',tmpunits,')'],'fontsize',14)
        set(gca,'fontsize',14)
        grid on
        set(gca,'gridcolor','k','gridalpha',.15)
        set(gca,'Color',[.9 .9 .9])
        box on
        ax=gca;set(ax,'Layer','bottom');ax.LineWidth=1;
        % Legend for both panels, as plot 6: one square per run in its color with its total N (N=0 for a run with no ASM obs of this type), then black thick RMS and black thin Bias
        hold on;clear lg
        for j=1:size(identexpshort,1);lg(j)=plot(NaN,NaN,'s','MarkerSize',11,'MarkerFaceColor',identexpcolors(j,:),'MarkerEdgeColor',identexpcolors(j,:));end
        lg(end+1)=plot(NaN,NaN,'-k','linewidth',3);lg(end+1)=plot(NaN,NaN,'-k','linewidth',1);hold off
        tmpnames={};for j=1:size(identexpshort,1);tmpnames{j}=[identexpshort{j},' N=',num2str(sum(nused(:,j)))];end
        lh=legend(ax1,lg,[tmpnames {'RMS','Bias'}],'location','northeast','Orientation','horizontal','NumColumns',size(lg,2));
        lh.FontSize=10;
        if sum(nused(:))==0
            tx=text(0.98,0.05,'Not Enough Data','HorizontalAlignment','right','VerticalAlignment','top','BackgroundColor', 'w','EdgeColor','k','fontsize',12,'units','normalized');
            set(tx, 'Layer', 'front')
        end
        set(gcf, 'InvertHardcopy', 'off')
        set(gcf,'Units','inches');
        screenposition = get(gcf,'Position');
        set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
        set(gcf, 'InvertHardcopy', 'off')
        if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='u/v ';else;tmpwind='';end % winds: u and v pooled, named in the title
        h1=text(0,1.133,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'Innovation RMS and Bias by Cycle}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized');
        h2=text(0,1.07,['\textbf{CYCLES: ',num2str(sum(sum(nused,2)>0)),'/',num2str(size(identinittimesunique,1)),'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
        htc=text(1,1.07,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized');
        % Bottom: number of obs used per cycle, one bar per run in its color, grouped by cycle (same x as the sawtooth); a run with no ASM obs of this type has no bars and takes no space
        ax2=subplot(3,4,[9:12]);
        hold on
        for j=1:size(identexpshort,1)
            if sum(nused(:,j))>0;tmpr=find(sum(nused,1)>0);tmpg=.7*min(1,size(identinittimesunique,1)/10);tmpw=tmpg/numel(tmpr);bar(nx-tmpg/2+(find(tmpr==j)-.5)*tmpw,nused(:,j),tmpw,'FaceColor',identexpcolors(j,:),'EdgeColor','none');end % the runs' bars fill .7 of each cycle's space, or less below 10 cycles so they are never wider than with 10
        end
        hold off
        xlim([.5 size(identinittimesunique,1)+.5])
        if size(identinittimesunique,1)>50
            set(gca,'xtick',1:4:100)
            set(gca,'xticklabel',identinittimesunique(1:4:end,:))
        elseif size(identinittimesunique,1)<=2 % 1 or 2 cycles: label each one
            set(gca,'xtick',1:size(identinittimesunique,1))
            set(gca,'xticklabel',identinittimesunique)
        else
            set(gca,'xtick',1:2:100)
            set(gca,'xticklabel',identinittimesunique(1:2:end,:))
        end
        set(gca,'XTickLabelRotation',90)
        ylabel('Number of Obs','fontsize',14)
        xlabel('Cycle Initialization Time','fontsize',14)
        set(gca,'fontsize',14)
        grid on
        set(gca,'gridcolor','k','gridalpha',.15)
        set(gca,'Color',[.9 .9 .9])
        box on
        ax=gca;set(ax,'Layer','bottom');ax.LineWidth=1;
        % Panels (figure units): top panel 0.45-0.90, bottom panel 0.20-0.39, room below for the rotated cycle labels and the x-axis label
        pos1=get(ax1,'Position');
        set(ax1,'position',[pos1(1) .45 pos1(3) .45])
        set(ax2,'position',[pos1(1) .20 pos1(3) .19])
        set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, .9, 0.96]); % maximize figure window
        % Legend once the axes have their final size: one row, or two if wider than the axes; the y limit is then raised so the lines end below it (as plot 4). Counts panel: from 0, 10% headroom
        drawnow;pos1=get(ax1,'Position');pos2=get(ax2,'Position');
        lp=get(lh,'Position');if lp(1)<pos1(1);lh.NumColumns=ceil(size(lg,2)/2);drawnow;lp=get(lh,'Position');end
        tmpyl=ylim(ax1);tmpmax=max([0;rmsob(:);rmsoa(:);biasob(:);biasoa(:)]);ylim(ax1,[tmpyl(1) max(tmpyl(2),tmpyl(1)+(tmpmax-tmpyl(1))/((lp(2)-pos1(2))/pos1(4)-.03))])
        if max(nused(:))>0;ylim(ax2,[0 1.1*max(nused(:))]);end
        % Checks: header, legend, and the cycle labels and x-axis label
        e1=get(h1,'Extent');if pos1(1)+(e1(1)+e1(3))*pos1(3)>1;fprintf('obsdiag plot 3 warning: %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype});end
        e2=get(h2,'Extent');etc=get(htc,'Extent');if e2(1)+e2(3)>etc(1)-.01;fprintf('obsdiag plot 3 warning: %s: the TC name runs into header line 2\n',identconvobslegend{filetype});end
        lp=get(lh,'Position');if lp(1)<pos1(1) || lp(1)+lp(3)>pos1(1)+pos1(3) || lp(2)<pos1(2);fprintf('obsdiag plot 3 warning: %s, %d runs: the legend runs past the top panel\n',identconvobslegend{filetype},size(identexpshort,1));end
        xl=get(ax2,'XLabel');xl.Units='normalized';e=get(xl,'Extent');if pos2(2)+e(2)*pos2(4)<0;fprintf('obsdiag plot 3 warning: %s: the x-axis label runs off the figure\n',identconvobslegend{filetype});end
        tmpaxes=findobj(hfig,'Type','axes');for k=1:numel(tmpaxes);if isprop(tmpaxes(k),'Toolbar');tmpaxes(k).Toolbar.Visible='off';end;end % no axes toolbar in the saved figure (as plots 6-8)
        ht=text(ax1,1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
        filename=[identtrackint,'/',identn,'_convsawtooth_',erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
        close all
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 4: O-B vs O-A Histogram, one per experiment (per TC; per cycle if identgraphicsobsdiag=1) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot4=1
    for filetype=1:size(identconvid_filename,1)
        % Final ranges, Dec 24: from all QC 0 recon obs of 14 TCs (OPER); stationPressure keeps its Dec 19 range
        % Fixed x-axis by variable, the same for every cycle, TC and experiment (not computed from the data): -histrange to histrange in 100 bins; the y-axis follows each figure's data
        if strcmp(obsdiagvar{filetype},'airTemperature');tmpunits='K';histrange=5;
        elseif strcmp(obsdiagvar{filetype},'specificHumidity');tmpunits='g/kg';histrange=7;
        elseif strcmp(obsdiagvar{filetype},'stationPressure');tmpunits='hPa';histrange=5;
        elseif strcmp(obsdiagvar{filetype},'windEastward');tmpunits='m/s';histrange=20;
        elseif strcmp(obsdiagvar{filetype},'radialVelocity');tmpunits='m/s';histrange=20;
        else;tmpunits=obsdiagvar{filetype};histrange=5;end
        histedges=linspace(-histrange,histrange,101);
        histwidth=histedges(2)-histedges(1);
        for j=1:size(identexpshort,1)
            d=obsdiagall{j}{filetype};
            d=d(d(:,6)==0,:); % ASM obs only
            for tmpcyc=0:size(identinittimesunique,1) % 0: all cycles (per TC); 1 to n: one cycle each, only if identgraphicsobsdiag=1 and the cycle has ASM obs
                if tmpcyc==0
                    tmpsel=true(size(d,1),1);
                    if sum(tmpsel)==0;fprintf('obsdiag plot 4: %s %s: no ASM obs, no figure\n',identconvobslegend{filetype},identexpshort{j});continue;end
                else
                    if identgraphicsobsdiag==0;break;end
                    tmpsel=d(:,15)==tmpcyc;
                    if sum(tmpsel)==0;continue;end
                end
                if strcmp(obsdiagvar{filetype},'windEastward') % wind speed for winds
                    tmpob=double(d(tmpsel,16));tmpoa=double(d(tmpsel,17));
                else
                    tmpob=double(d(tmpsel,7));tmpoa=double(d(tmpsel,8));
                end
                tmpok=~isnan(tmpob) & ~isnan(tmpoa);tmpob=tmpob(tmpok);tmpoa=tmpoa(tmpok);
                nhist=size(tmpob,1);
                % Number of obs per bin, as GROOT's histograms (runverif_statsing.m lines 21140-21151; runverif_convsing.m lines 696-720); obs beyond the axis range are counted in the legend
                countob=histcounts(tmpob,histedges);
                countoa=histcounts(tmpoa,histedges);
                beyondob=100*sum(abs(tmpob)>histrange)/max(nhist,1);
                beyondoa=100*sum(abs(tmpoa)>histrange)/max(nhist,1);
                tmppeak=max([countob countoa]); % tallest bar; the y-axis is set from it once the legend is placed
                spPos=[0.11 0.13+.05 0.75 0.75-.05]; % as runverif_statsing.m (MAE and histogram plots)
                set(0,'defaultfigurecolor',[1 1 1]) % figure background color
                hfig=figure;
                set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
                ax1=subplot(3,4,[1:8]);
                hold on
                clear l
                % Solid colors, with the overlap (the shorter of the two bars) drawn on top as its own bar: EPS has no transparency, so see-through bars would hide each other
                l(1)=bar(histedges(1:end-1)+histwidth/2,countob,1,'FaceColor',[.36 .628 .805],'EdgeColor',[.15 .15 .15]);
                l(2)=bar(histedges(1:end-1)+histwidth/2,countoa,1,'FaceColor',[.87 .555 .419],'EdgeColor',[.15 .15 .15]);
                bar(histedges(1:end-1)+histwidth/2,min(countob,countoa),1,'FaceColor',[.654 .446 .381],'EdgeColor',[.15 .15 .15]);
                l(3)=plot([0 0],[0 1],'--k','linewidth',2);
                l(4)=plot([mean(tmpob) mean(tmpob)],[0 1],'-b','linewidth',2);
                l(5)=plot([mean(tmpoa) mean(tmpoa)],[0 1],'-r','linewidth',2);
                hold off
                xlim([-histrange histrange])
                xlabel(['Innovation (',tmpunits,')'],'fontsize',20)
                ylabel('Frequency','fontsize',20) % as runverif_statsing.m line 21151
                set(gca,'fontsize',20) % axis labels and ticks as GROOT's MAE plots (runverif_statsing.m lines 1843-1845)
                grid on
                set(gca,'gridcolor','k','gridalpha',.15)
                set(gca,'Color',[.9 .9 .9])
                box on
                ax=gca;set(ax,'Layer','bottom');ax.LineWidth=1; % grid behind the bars, as GROOT's MAE plots (runverif_statsing.m line 1882)
                set(gca,'plotboxaspectratio',[1 1 1])
                lh=legend(l,{['O-B (',num2str(beyondob,'%.1f'),'% beyond \pm',num2str(histrange),')'],['O-A (',num2str(beyondoa,'%.1f'),'% beyond \pm',num2str(histrange),')'],'Zero',['Mean O-B (',num2str(mean(tmpob),'%+.2f'),')'],['Mean O-A (',num2str(mean(tmpoa),'%+.2f'),')']},'location','northeast'); % % beyond the axis range with the shading, the mean with its line
                lh.FontSize=10;
                if nhist==0
                    tx=text(0.98,0.05,'Not Enough Data','HorizontalAlignment','right','VerticalAlignment','top','BackgroundColor', 'w','EdgeColor','k','fontsize',12,'units','normalized');
                    set(tx, 'Layer', 'front')
                end
                set(gcf, 'InvertHardcopy', 'off')
                set(gcf,'Units','inches');
                screenposition = get(gcf,'Position');
                set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
                set(gcf, 'InvertHardcopy', 'off')
                htc=text(1,1.045,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized');
                if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='Wind Speed ';else;tmpwind='';end % winds: wind speed
                h1=text(0,1.085,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'Innovations}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized'); % title at 1.065 as runverif_statsing.m's histograms (lines 21187-21195); line 2 left at 1.027 in 10 pt, right at 1.03 in 14 pt as runverif_convcomp.m lines 130-132
                if tmpcyc==0
                    tmpphrase=['CYCLES: ',num2str(size(unique(d(:,15)),1)),'/',num2str(size(identinittimesunique,1))];
                else
                    tmpphrase=['INIT: ',identinittimesunique(tmpcyc,:)];
                end
                h2=text(0,1.045,['\textbf{',tmpphrase,' $\mid$ N=',num2str(nhist),'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
                set(gca,'position',[spPos(1)+.02 spPos(2)+.05 spPos(3) spPos(4)]) % size and aspect ratio as GROOT's MAE and histogram plots (runverif_statsing.m lines 1842, 1884-1885)
                set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, .72, 0.96]); % maximize figure window
                % y-axis: 10% headroom above the tallest bar, more if needed so the tallest bar ends below the legend (the legend's size is fixed in points, so it is measured once the axes have their final size)
                if tmppeak==0
                    histymax=1;
                else
                    tmplp=get(lh,'Position');tmpap=get(gca,'Position');tmplb=(tmplp(2)-tmpap(2))/tmpap(4); % legend bottom as a fraction of the axes height
                    histymax=max(1.1*tmppeak,tmppeak/(tmplb-.03));
                end
                ylim([0 histymax])
                set(l(3:5),'YData',[0 histymax])
                % Experiment top right on header line 1, above the TC; checks once the axes have their final size (text widths are fixed in points)
                drawnow;hexp=text(1,1.085,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized');
                % Title: if it runs into the experiment name, its font steps down from 14 pt by half points until it clears, not below 10 pt
                e1=get(h1,'Extent');e3=get(hexp,'Extent');tmpfs=14;while e1(1)+e1(3)>e3(1)-.01 && tmpfs>10;tmpfs=tmpfs-.5;set(h1,'fontsize',tmpfs);e1=get(h1,'Extent');end
                if tmpfs<14;fprintf('obsdiag plot 4: %s %s: title shrunk to %.1f pt to clear the experiment name\n',identconvobslegend{filetype},identexpshort{j},tmpfs);end
                if e1(1)+e1(3)>e3(1)-.01;fprintf('obsdiag plot 4 warning: %s %s: the title runs into the experiment name\n',identconvobslegend{filetype},identexpshort{j});end
                e2=get(h2,'Extent');etc=get(htc,'Extent');if e2(1)+e2(3)>etc(1)-.01;fprintf('obsdiag plot 4 warning: %s %s: the TC name runs into header line 2\n',identconvobslegend{filetype},identexpshort{j});end
                tmpfp=getpixelposition(hfig);tmppp=getpixelposition(gca);tmps=min(tmppp(3:4));tmpbx=tmppp(1)+(tmppp(3)-tmps)/2; % the square plot box (pixels)
                e1=get(h1,'Extent');if tmpbx+(e1(1)+e1(3))*tmps>tmpfp(3);fprintf('obsdiag plot 4 warning: %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},identexpshort{j});end
                axes(ax1);ht=text(1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
                if tmpcyc==0
                    filename=[identtrackint,'/',identn,'_convhist_',identexpshort{j},'_',erase(erase(identconvobslegend{filetype}," "),"-")];
                else
                    filename=[identtrackint,'/',identn,'_convhist_',identinittimesunique(tmpcyc,:),'_',identexpshort{j},'_',erase(erase(identconvobslegend{filetype}," "),"-")];
                end
                if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
                close all
            end
        end
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 5: Obs Maps (OBS, O-B, O-A), one per experiment and cycle (identgraphicsobsdiag=1 only) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot5=1
    if identgraphicsobsdiag==0;break;end
    identdepcolors=[128 0 0;230 100 30;250 175 95;165 215 145;50 160 50;0 70 20]/255; % O-B and O-A: browns below 0, greens above
    % Every map of a cycle has the same storm center, so the three basemaps are drawn once per cycle; only the plotted obs, titles, header and legend are redrawn for each experiment and obs type
    for identloop=1:size(identinittimesunique,1)
        tmpany=0;
        for j=1:size(identexpshort,1);for filetype=1:size(identconvid_filename,1);if any(obsdiagall{j}{filetype}(:,15)==identloop & obsdiagall{j}{filetype}(:,6)==0);tmpany=1;end;end;end
        if tmpany==0;continue;end % only cycles with ASM obs
        tmpcx=obsdiagcenter(identloop,1);tmpcy=obsdiagcenter(identloop,2);
        set(0,'defaultfigurecolor',[1 1 1]) % figure background color
        hfig=figure;
        set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
        clear ax cb
        for tmppanel=1:3
            ax(tmppanel)=subplot(1,3,tmppanel);
            h=fill([200,-200,-200,200],[-90,-90,90,90],[.5 .8 1]); % map background as runverif_convsing.m lines 244-245
            hold on;borders('countries','facecolor',[.9 .9 .9]);borders('continental us','k');
            for tmph=findobj(gca,'Type','patch')';if max(tmph.XData)<tmpcx-7 || min(tmph.XData)>tmpcx+7 || max(tmph.YData)<tmpcy-7 || min(tmph.YData)>tmpcy+7;delete(tmph);end;end % delete the country shapes entirely outside the largest map box: they never show, and drawing them takes most of a map's time
            axis([tmpcx-7 tmpcx+7 tmpcy-7 tmpcy+7]) % as runverif_convsing.m line 254 (HAFS); reset for each map below (radial velocity: +-4 deg)
            for tmpring=100:100:1000 % rings every 100 km from GROOT's storm center (radius in degrees, km/111.11, as runverif_convsing.m lines 255-258)
                viscircles([tmpcx tmpcy],tmpring/111.11,'Color',[.5 .5 .5],'linewidth',.5,'linestyle','--','EnhanceVisibility',0);
            end
            plot(tmpcx,tmpcy,'o','markerfacecolor',[.5 .5 .5],'markersize',2,'markeredgecolor',[.5 .5 .5]);
            xlabel('Longitude','fontsize',14)
            if tmppanel==1;ylabel('Latitude','fontsize',14);end % left map only: on the others it would run into the colorbar numbers of the map to the left
            set(gca,'fontsize',14)
            set(gca,'plotboxaspectratio',[1 1 1])
            box on
            set(gca,'Layer','top');set(gca,'LineWidth',1);
            cb(tmppanel)=colorbar; % made once; its colors and range are set for each map
            cb(tmppanel).FontSize=12;
        end
        for tmppanel=1:3;set(ax(tmppanel),'position',[.05+(tmppanel-1)*.32 .17 .24 .58]);end % three square panels across the figure, header above
        set(gcf, 'InvertHardcopy', 'off')
        set(gcf,'Units','inches');
        screenposition = get(gcf,'Position');
        set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
        set(gcf, 'InvertHardcopy', 'off')
        for tmppanel=1:3;ht=text(ax(tmppanel),1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');end % one tag under each side-by-side panel
        htc=text(ax(3),1,1.155,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized'); % the TC (header line 2, right), the same on every map of this figure
        for filetype=1:size(identconvid_filename,1)
            % Fixed color ranges by variable, the same for every cycle, TC and experiment: OBS from obsrange(1) to obsrange(2) in obscolors colors, O-B and O-A from -deprange to deprange in depcolors colors (numbers of colors chosen so the colorbar steps are round)
            % Final ranges, Dec 24: from all QC 0 recon obs of 14 TCs (OPER); stationPressure keeps its Dec 19 range
            % Map box: GROOT's +-7 deg around the center (runverif_convsing.m line 254), +-4 deg for radial velocity (tmpbox)
            if strcmp(obsdiagvar{filetype},'airTemperature');tmpunits='K';obsrange=[215 305];obscolors=9;deprange=3;depcolors=6;tmpbox=7;
            elseif strcmp(obsdiagvar{filetype},'specificHumidity');tmpunits='g/kg';obsrange=[0 24];obscolors=8;deprange=4;depcolors=8;tmpbox=7;
            elseif strcmp(obsdiagvar{filetype},'stationPressure');tmpunits='hPa';obsrange=[940 1020];obscolors=8;deprange=3;depcolors=6;tmpbox=7;
            elseif strcmp(obsdiagvar{filetype},'windEastward');tmpunits='m/s';obsrange=[0 80];obscolors=8;deprange=12;depcolors=6;tmpbox=7;
            elseif strcmp(obsdiagvar{filetype},'radialVelocity');tmpunits='m/s';obsrange=[-45 45];obscolors=6;deprange=15;depcolors=6;tmpbox=4;
            else;tmpunits=obsdiagvar{filetype};obsrange=[0 1];obscolors=8;deprange=3;depcolors=6;tmpbox=7;end
            for j=1:size(identexpshort,1)
                d=double(obsdiagall{j}{filetype});
                tmpasm=d(:,15)==identloop & d(:,6)==0;
                if sum(tmpasm)==0;continue;end
                tmprej=d(:,15)==identloop & d(:,6)==19; % REJ: gross
                if strcmp(obsdiagvar{filetype},'windEastward') % wind speed for winds
                    tmpobs=d(:,20);tmpob=d(:,16);tmpoa=d(:,17);
                else
                    tmpobs=d(:,18);tmpob=d(:,7);tmpoa=d(:,8);
                end
                tmpok=find(tmpasm & ~isnan(tmpob) & ~isnan(tmpoa));
                tmpout=sum((tmpasm | tmprej) & (abs(d(:,3)-obsdiagcenter(identloop,1))>tmpbox | abs(d(:,2)-obsdiagcenter(identloop,2))>tmpbox)); % plotted obs (ASM and REJ: gross) outside the map box
                hdat=gobjects(0); % everything drawn for this map, deleted after saving
                for tmppanel=1:3
                    hold(ax(tmppanel),'on') % axes handles throughout: each axes() call redraws all three bordered panels (~8 s)
                    axis(ax(tmppanel),[tmpcx-tmpbox tmpcx+tmpbox tmpcy-tmpbox tmpcy+tmpbox])
                    for tmpring=100:100:600 % ring labels, for rings inside the box
                        if tmpring/111.11<=tmpbox-.3;hdat(end+1)=text(ax(tmppanel),tmpcx,tmpcy-tmpring/111.11,[num2str(tmpring),' km'],'HorizontalAlignment','center','VerticalAlignment','top','fontsize',8,'color',[.5 .5 .5]);end
                    end
                    if tmppanel==1 % OBS: ASM obs, then REJ: gross obs on top (black outline, their count in the legend); the count outside the map box on the right of the title
                        hdat(end+1)=scatter(ax(tmppanel),d(tmpasm,3),d(tmpasm,2),8,tmpobs(tmpasm),'filled');
                        if sum(tmprej)>0
                            hdat(end+1)=scatter(ax(tmppanel),d(tmprej,3),d(tmprej,2),10,tmpobs(tmprej),'filled','MarkerEdgeColor','k','LineWidth',.5);
                            hdat(end+1)=scatter(ax(tmppanel),NaN,NaN,10,'w','filled','MarkerEdgeColor','k','LineWidth',.5); % legend marker
                            lh=legend(ax(tmppanel),hdat(end),['REJ: gross N=',num2str(sum(tmprej))],'location','northeast');lh.FontSize=8;hdat(end+1)=lh;
                        end
                        colormap(ax(tmppanel),interp1(1:8,jet(8),linspace(1,8,obscolors)));caxis(ax(tmppanel),obsrange);
                        cb(tmppanel).Ticks=linspace(obsrange(1),obsrange(2),obscolors+1);
                        tmptitle='OBS';tmpstats='';
                        if tmpout>0;tmpstats=['Outside map: ',num2str(tmpout)];end
                    else % O-B or O-A of the ASM obs, largest departures on top
                        if tmppanel==2;tmpx=tmpob;tmptitle='O$\mathbf{-}$B';else;tmpx=tmpoa;tmptitle='O$\mathbf{-}$A';end
                        [~,tmpord]=sort(abs(tmpx(tmpok)));
                        hdat(end+1)=scatter(ax(tmppanel),d(tmpok(tmpord),3),d(tmpok(tmpord),2),8,tmpx(tmpok(tmpord)),'filled');
                        colormap(ax(tmppanel),[interp1(1:3,identdepcolors(1:3,:),linspace(1,3,depcolors/2));interp1(1:3,identdepcolors(4:6,:),linspace(1,3,depcolors/2))]);caxis(ax(tmppanel),[-deprange deprange]);
                        cb(tmppanel).Ticks=linspace(-deprange,deprange,depcolors+1);
                        tmpstats=['Bias: ',num2str(mean(tmpx(tmpok)),'%.2f'),' $\mid$ RMSE: ',num2str(sqrt(mean(tmpx(tmpok).^2)),'%.2f')];
                    end
                    hold(ax(tmppanel),'off')
                    hdat(end+1)=text(ax(tmppanel),0,1.01,['\textbf{',tmptitle,'}'],'HorizontalAlignment','left','VerticalAlignment','bottom','fontsize',12,'fontweight','bold','interpreter','latex','units','normalized'); % panel name on the left
                    if isempty(tmpstats)==0;hdat(end+1)=text(ax(tmppanel),1,1.01,['\textbf{',tmpstats,'}'],'HorizontalAlignment','right','VerticalAlignment','bottom','fontsize',12,'fontweight','bold','interpreter','latex','units','normalized');end % bias and RMSE on the right
                end
                if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='Wind Speed ';else;tmpwind='';end % winds: wind speed
                hdat(end+1)=text(ax(1),0,1.22,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'Observations and Innovations (',tmpunits,')}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized'); % units once in the header (a colorbar label would run into the next panel)
                hdat(end+1)=text(ax(1),0,1.155,['\textbf{INIT: ',identinittimesunique(identloop,:),' $\mid$ N=',num2str(size(tmpok,1)),'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
                e1=get(hdat(end-1),'Extent');e2=get(hdat(end),'Extent');etc=get(htc,'Extent');tmpp1=getpixelposition(ax(1));tmpp3=getpixelposition(ax(3));tmps=min(tmpp1(3:4));tmpfp=getpixelposition(hfig); % the square map boxes (pixels); header line 2 starts over the left map and ends over the right one
                if tmpp1(1)+(tmpp1(3)-tmps)/2+(e2(1)+e2(3)+.01)*tmps>tmpp3(1)+(tmpp3(3)-tmps)/2+etc(1)*tmps;fprintf('obsdiag plot 5 warning: %s %s: the TC name runs into header line 2\n',identconvobslegend{filetype},identexpshort{j});end
                if tmpp1(1)+(tmpp1(3)-tmps)/2+(e1(1)+e1(3))*tmps>tmpfp(3);fprintf('obsdiag plot 5 warning: %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},identexpshort{j});end
                hdat(end+1)=text(ax(3),1,1.22,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized'); % experiment top right on header line 1, above the TC
                filename=[identtrackint,'/',identn,'_convmap_',identinittimesunique(identloop,:),'_',identexpshort{j},'_',erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;f = getframe(hfig);imwrite(f.cdata,[filename,'.png'],'png');end;
                delete(hdat)
            end
        end
        close all
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 6: Vertical Profiles of O-B and O-A RMS (6a) and Bias (6b), ASM | Matched %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot6=1
    identlayer=50; % pressure layer size (hPa); layers run from 0 to 1100 hPa, so dropsonde obs at 1070.0 hPa fall in the 1050-1100 hPa layer
    tmpedges=0:identlayer:1100;tmpmid=tmpedges(1:end-1)+identlayer/2;
    for filetype=1:size(identconvid_filename,1)
        if strcmp(obsdiagvar{filetype},'airTemperature');tmpunits='K';
        elseif strcmp(obsdiagvar{filetype},'specificHumidity');tmpunits='g/kg';
        elseif strcmp(obsdiagvar{filetype},'stationPressure');tmpunits='hPa';
        elseif strcmp(obsdiagvar{filetype},'windEastward');tmpunits='m/s';
        elseif strcmp(obsdiagvar{filetype},'radialVelocity');tmpunits='m/s';
        else;tmpunits=obsdiagvar{filetype};end
        % Obs used per run: ASM = QC 0 only, in every run (a run with none has no line and "(N=0)" in the legend); Matched = obsdiagmatch(:,1)
        % Per run and layer: RMS and bias of O-B and O-A (u and v pooled for winds) and N (ob locations)
        clear rms bias nlay
        tmpp=[];tmpcyc={[],[]};tmpout=[0 0];
        for j=1:size(identexpshort,1)
            d=double(obsdiagall{j}{filetype});
            for tmppanel=1:2
                if tmppanel==1;tmpsel=d(:,6)==0;else;tmpsel=obsdiagmatch{j}{filetype}(:,1);end
                tmpp=[tmpp;d(tmpsel,4)];tmpcyc{tmppanel}=[tmpcyc{tmppanel};d(tmpsel,15)];
                tmpout(tmppanel)=tmpout(tmppanel)+sum(tmpsel & (d(:,4)<50 | d(:,4)>1100)); % obs outside the fixed 50-1100 hPa axis
                for k=1:size(tmpmid,2)
                    tmpk=tmpsel & d(:,4)>=tmpedges(k) & (d(:,4)<tmpedges(k+1) | (k==size(tmpmid,2) & d(:,4)==tmpedges(k+1))); % 1100 hPa in the last layer, as discretize
                    if strcmp(obsdiagvar{filetype},'windEastward')
                        tmpob=[d(tmpk,7);d(tmpk,10)];tmpoa=[d(tmpk,8);d(tmpk,11)];
                    else
                        tmpob=d(tmpk,7);tmpoa=d(tmpk,8);
                    end
                    tmpok=~isnan(tmpob) & ~isnan(tmpoa);
                    nlay(k,j,tmppanel)=sum(tmpk);
                    if sum(tmpok)>0
                        rms(k,j,tmppanel,1)=sqrt(mean(tmpob(tmpok).^2));rms(k,j,tmppanel,2)=sqrt(mean(tmpoa(tmpok).^2));
                        bias(k,j,tmppanel,1)=mean(tmpob(tmpok));bias(k,j,tmppanel,2)=mean(tmpoa(tmpok));
                    else
                        rms(k,j,tmppanel,1:2)=NaN;bias(k,j,tmppanel,1:2)=NaN;
                    end
                end
            end
        end
        % Single-level types (every used ob at one pressure, or no pressure) are skipped, detected from the data
        if size(unique(round(tmpp(~isnan(tmpp))*10)),1)<=1
            fprintf('obsdiag plot 6: %s (%d) skipped (single level or no obs)\n',identconvobslegend{filetype},identconvobstype(filetype));
            continue
        end
        tmpylim=[50 1100]; % fixed pressure axis for every multi-level type (ASM and Matched)
        if sum(tmpout)>0;fprintf('obsdiag plot 6 warning: %s (%d): obs outside 50-1100 hPa not shown: %d ASM, %d Matched (summed over runs)\n',identconvobslegend{filetype},identconvobstype(filetype),tmpout(1),tmpout(2));end
        for tmpstat=1:2 % 6a RMS, 6b bias
            if tmpstat==1;tmpval=rms;tmpword='RMS';tmpfile='_convprofrms_';else;tmpval=bias;tmpword='Bias';tmpfile='_convprofbias_';end
            tmpx=tmpval(:);tmpx=tmpx(~isnan(tmpx)); % x range from both ASM and Matched, so the two figures compare directly
            if isempty(tmpx);tmpxlim=[0 1];elseif tmpstat==1;tmpxlim=[0 1.1*max(tmpx)];else;tmpxlim=[min([tmpx;0]) max([tmpx;0])]+[-.1 .1]*max(max(abs(tmpx)),.1);end
            for tmppanel=1:2 % one figure each: ASM, Matched
                if tmppanel==1;tmptitle='ASM';tmpsub='ASM';else;tmptitle='Matched';tmpsub='Matched';end
                spPos=[0.11 0.13+.05 0.75 0.75-.05]; % as plot 4 and runverif_statsing.m (MAE and histogram plots)
                set(0,'defaultfigurecolor',[1 1 1]) % figure background color
                hfig=figure;
                set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
                ax1=subplot(3,4,[1:8]);
                hold on
                if tmpstat==2;plot([0 0],[0 1100],'k','linewidth',1.5);end
                for j=1:size(identexpshort,1)
                    plot(squeeze(tmpval(:,j,tmppanel,1)),tmpmid,'-','Color',identexpcolors(j,:),'linewidth',2.5);
                    plot(squeeze(tmpval(:,j,tmppanel,2)),tmpmid,'--','Color',identexpcolors(j,:),'linewidth',2.5);
                end
                % Legend entries: one square per run in its color, then black solid O-B and black dashed O-A
                clear lg
                for j=1:size(identexpshort,1);lg(j)=plot(NaN,NaN,'s','MarkerSize',11,'MarkerFaceColor',identexpcolors(j,:),'MarkerEdgeColor',identexpcolors(j,:));end
                lg(end+1)=plot(NaN,NaN,'-k','linewidth',2.5);lg(end+1)=plot(NaN,NaN,'--k','linewidth',2.5);
                hold off
                set(gca,'YDir','reverse')
                ylim(tmpylim);xlim(tmpxlim)
                set(gca,'ytick',0:100:1100)
                xlabel(['Innovation ',tmpword,' (',tmpunits,')'],'fontsize',20)
                ylabel('Pressure (hPa)','fontsize',20)
                set(gca,'fontsize',20) % axis labels and ticks as GROOT's MAE plots (runverif_statsing.m lines 1843-1845)
                grid on
                set(gca,'gridcolor','k','gridalpha',.15)
                set(gca,'Color',[.9 .9 .9])
                box on
                set(gca,'Layer','bottom');set(gca,'LineWidth',1); % grid behind the lines, as GROOT's MAE plots (runverif_statsing.m line 1882)
                set(gca,'plotboxaspectratio',[1 1 1])
                % N per layer right of the panel: ASM colored by run with a black "/"; Matched is the same for every run (black)
                text(1.02,1.01,'\textbf{N}','HorizontalAlignment','left','VerticalAlignment','bottom','fontsize',10,'interpreter','latex','units','normalized')
                clear tn
                tn=[];
                tmprow=find(sum(nlay(:,:,tmppanel),2)>0 & tmpmid'>tmpylim(1))'; % layers inside the axis
                for k=tmprow
                    if tmppanel==1
                        tmpstr='';
                        for j=1:size(identexpshort,1)
                            if j>1;tmpstr=[tmpstr,'\color{black} / '];end
                            tmpstr=[tmpstr,'\color[rgb]{',num2str(identexpcolors(j,:),'%.3f,%.3f,%.3f'),'}',num2str(nlay(k,j,tmppanel))];
                        end
                    else
                        tmpstr=num2str(nlay(k,1,tmppanel));
                    end
                    tn(end+1)=text(1.02,(tmpylim(2)-tmpmid(k))/diff(tmpylim),tmpstr,'HorizontalAlignment','left','VerticalAlignment','middle','fontsize',8,'interpreter','tex','units','normalized');
                end
                if sum(sum(nlay(:,:,tmppanel)))==0;text(0.98,0.05,'Not Enough Data','HorizontalAlignment','right','VerticalAlignment','top','BackgroundColor','w','EdgeColor','k','fontsize',12,'units','normalized');end
                set(gcf, 'InvertHardcopy', 'off')
                set(gcf,'Units','inches');
                screenposition = get(gcf,'Position');
                set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
                set(gcf, 'InvertHardcopy', 'off')
                if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='u/v ';else;tmpwind='';end % winds: u and v pooled, named in the title
                h1=text(0,1.085,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'Innovation ',tmpword,' by ',num2str(identlayer),' hPa Layer}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized'); % header lines as plot 4
                h2=text(0,1.045,['\textbf{CYCLES: ',num2str(size(unique(tmpcyc{tmppanel}),1)),'/',num2str(size(identinittimesunique,1)),' $\mid$ ',tmptitle,'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
                htc=text(1,1.045,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized'); % header lines a little higher than GROOT's MAE plots, so the parentheses clear the frame
                set(gca,'position',[spPos(1)+.02 spPos(2)+.05 spPos(3) spPos(4)]) % size and aspect ratio as plot 4 (GROOT's MAE plots, runverif_statsing.m lines 1842, 1884-1885)
                set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, .72, 0.96]); % maximize figure window
                % The square plot box inside the axes position (pixels), for the legend and the N column check
                drawnow;tmpfp=getpixelposition(hfig);tmppp=getpixelposition(ax1);tmps=min(tmppp(3:4));tmpbx=tmppp(1)+(tmppp(3)-tmps)/2;tmpby=tmppp(2)+(tmppp(4)-tmps)/2;
                % Legend below the x-axis label, outside the axes, centered under the panel: one row if it fits the panel width, else two rows (as plot 2)
                tmpnames=identexpshort';if tmppanel==1;for j=1:size(identexpshort,1);if sum(obsdiagall{j}{filetype}(:,6)==0)==0;tmpnames{j}=[identexpshort{j},' (N=0)'];end;end;end % a run with no ASM obs of this type
                lh=legend(ax1,lg,[tmpnames {'O-B','O-A'}],'Orientation','horizontal','NumColumns',size(lg,2));
                lh.FontSize=10;lh.Units='pixels';
                if lh.Position(3)>tmps;lh.NumColumns=ceil(size(lg,2)/2);end
                lp=lh.Position;xl=get(ax1,'XLabel');xl.Units='normalized';tmplab=-xl.Extent(2)*tmps; % depth of the tick and x-axis labels below the plot box (pixels)
                lh.Position=[tmpbx+tmps/2-lp(3)/2 tmpby-tmplab-8-lp(4) lp(3) lp(4)];
                if lh.Position(1)<0 || lh.Position(1)+lh.Position(3)>tmpfp(3) || lh.Position(2)<0;fprintf('obsdiag plot 6 warning: %s %s %s, %d runs: the legend runs off the figure\n',identconvobslegend{filetype},tmpword,tmpsub,size(identexpshort,1));end
                % N column: with more than 3 runs the font shrinks until the widest row fits the figure, not below 7 pt; if 7 pt doesn't fit, every count of 10,000 or more in the figure is given in thousands (e.g., 16k)
                for tmpfs=[7.5 7 0]
                    tmpe=0;for k=1:numel(tn);e=get(tn(k),'Extent');tmpe=max(tmpe,e(1)+e(3));end
                    if tmpbx+tmpe*tmps<=tmpfp(3);break;end
                    if tmpfs>0 && size(identexpshort,1)>3;set(tn,'fontsize',tmpfs);end
                end
                if tmpbx+tmpe*tmps>tmpfp(3) && size(identexpshort,1)>3 && tmppanel==1
                    tmpe=0;
                    for k=1:numel(tn)
                        tmpstr='';
                        for j=1:size(identexpshort,1)
                            tmpn=nlay(tmprow(k),j,tmppanel);if tmpn>=10000;tmpn=[num2str(round(tmpn/1000)),'k'];else;tmpn=num2str(tmpn);end
                            if j>1;tmpstr=[tmpstr,'\color{black} / '];end
                            tmpstr=[tmpstr,'\color[rgb]{',num2str(identexpcolors(j,:),'%.3f,%.3f,%.3f'),'}',tmpn];
                        end
                        set(tn(k),'String',tmpstr);e=get(tn(k),'Extent');tmpe=max(tmpe,e(1)+e(3));
                    end
                    fprintf('obsdiag plot 6: %s %s %s, %d runs: counts of 10,000 or more given in thousands (k) to fit the figure\n',identconvobslegend{filetype},tmpword,tmpsub,size(identexpshort,1));
                end
                if tmpbx+tmpe*tmps>tmpfp(3);fprintf('obsdiag plot 6 warning: %s %s %s, %d runs: the N column runs off the figure\n',identconvobslegend{filetype},tmpword,tmpsub,size(identexpshort,1));end
                e1=get(h1,'Extent');if tmpbx+(e1(1)+e1(3))*tmps>tmpfp(3);fprintf('obsdiag plot 6 warning: %s %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},tmpword,tmpsub);end
                e2=get(h2,'Extent');etc=get(htc,'Extent');if e2(1)+e2(3)>etc(1)-.01;fprintf('obsdiag plot 6 warning: %s %s %s: the TC name runs into header line 2\n',identconvobslegend{filetype},tmpword,tmpsub);end
                tmpaxes=findobj(hfig,'Type','axes');for k=1:numel(tmpaxes);if isprop(tmpaxes(k),'Toolbar');tmpaxes(k).Toolbar.Visible='off';end;end % no axes toolbar in the saved figure (plotting can bring it back)
                ht=text(ax1,1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
                filename=[identtrackint,'/',identn,tmpfile,tmpsub,'_',erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
                close all
            end
        end
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 7: RP Grid, O-B RMS % Skill over the Reference by Layer and Distance (matched obs) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot7=1
    % Reference: GROOT's baseline (identexpsigimpshort); experiment 1 if it is not one of the runs
    identref=find(strcmp(identexpshort,identexpsigimpshort));
    if isempty(identref);identref=1;fprintf('obsdiag plot 7: reference %s is not a run here; using %s\n',identexpsigimpshort,identexpshort{1});end
    run customcolorbars % GROOT's colors (negposc, drywetc)
    tmpedges=0:50:1100;tmpdedges=[0,75,250,10000]; % 50 hPa layers; GROOT's distance bins (runverif_convsing.m lines 331-336)
    tmpdlabel={'<75 km','75-250 km','>250 km'};
    for filetype=1:size(identconvid_filename,1)
        tmpp=[];
        for j=1:size(identexpshort,1);tmpp=[tmpp;double(obsdiagall{j}{filetype}(obsdiagmatch{j}{filetype}(:,1),4))];end
        tmpsingle=size(unique(round(tmpp(~isnan(tmpp))*10)),1)<=1; % single-level type: one row, no All row (detected from the data)
        for j=setdiff(1:size(identexpshort,1),identref)
            % Per cell (layer x distance bin): O-B RMS of the matched obs in this run and in the reference (u and v pooled for winds), N = matched ob locations
            clear rmsc nc rmsall nall tmpcyc
            if tmpsingle==1;tmpnk=1;else;tmpnk=size(tmpedges,2)-1;end % layers (one row if single level)
            for tmprun=1:2
                if tmprun==1;jj=j;else;jj=identref;end
                d=double(obsdiagall{jj}{filetype});d=d(obsdiagmatch{jj}{filetype}(:,1),:);
                if tmpsingle==1;Y1=ones(size(d,1),1);else;Y1=discretize(d(:,4),tmpedges);end
                Y2=discretize(d(:,13),tmpdedges);
                for k=1:tmpnk
                    for m=1:3 % distance bins
                        tmpk=Y1==k & Y2==m;
                        if strcmp(obsdiagvar{filetype},'windEastward');tmpob=[d(tmpk,7);d(tmpk,10)];else;tmpob=d(tmpk,7);end
                        tmpob=tmpob(~isnan(tmpob));
                        nc(k,m,tmprun)=sum(tmpk);
                        if isempty(tmpob);rmsc(k,m,tmprun)=NaN;else;rmsc(k,m,tmprun)=sqrt(mean(tmpob.^2));end
                    end
                end
                if tmprun==1;if tmpsingle==0;tmpout=sum(d(:,4)<50 | d(:,4)>1100);else;tmpout=0;end;end % this run's matched obs outside the fixed 50-1100 hPa axis
                for m=1:3 % All row: all layers shown (50-1100 hPa), one distance bin
                    if tmpsingle==1;tmpk=Y2==m;else;tmpk=Y1>=2 & Y2==m;end
                    if strcmp(obsdiagvar{filetype},'windEastward');tmpob=[d(tmpk,7);d(tmpk,10)];else;tmpob=d(tmpk,7);end
                    tmpob=tmpob(~isnan(tmpob));
                    nall(m,tmprun)=sum(tmpk);
                    if isempty(tmpob);rmsall(m,tmprun)=NaN;else;rmsall(m,tmprun)=sqrt(mean(tmpob.^2));end
                end
                tmpcyc{tmprun}=unique(d(:,15));
            end
            imp=100*(1-rmsc(:,:,1)./rmsc(:,:,2)); % GROOT's formula: 100 x (1 - experiment / reference); positive = experiment better
            impall=100*(1-rmsall(:,1)./rmsall(:,2));
            if tmpsingle==1;tmprows=1;else;tmprows=2:tmpnk;end % fixed 50-1100 hPa (21 rows of 50 hPa) for every multi-level type; rows with no obs stay white
            if tmpout>0;fprintf('obsdiag plot 7 warning: %s, %s: %d matched obs outside 50-1100 hPa not shown\n',identconvobslegend{filetype},identexpshort{j},tmpout);end
            set(0,'defaultfigurecolor',[1 1 1]) % figure background color
            hfig=figure;
            set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
            ax1=subplot(3,4,[1:8]);
            imagesc(imp(tmprows,:),'AlphaData',~isnan(imp(tmprows,:)))
            hold on
            for m=1:2;plot([m+.5 m+.5],[.5 size(tmprows,2)+.5],'k','linewidth',.5);end % cell borders (50 hPa layers)
            for k=1:size(tmprows,2)-1;plot([.5 3.5],[k+.5 k+.5],'k','linewidth',.5);end
            for k=1:size(tmprows,2)
                for m=1:3
                    if nc(tmprows(k),m,1)>0
                        if abs(imp(tmprows(k),m))>20/2;tmpcol='w';else;tmpcol='k';end % white text beyond half the color range, as GROOT (runverif_statsing.m line 4085)
                        text(m,k,['\bf',num2str(round(imp(tmprows(k),m))),'%\rm {\fontsize{8}(',num2str(nc(tmprows(k),m,1)),')}'],'HorizontalAlignment','center','VerticalAlignment','middle','fontsize',11,'color',tmpcol,'interpreter','tex'); % cell text: % (bold) and N on one line
                    end
                end
            end
            hold off
            colormap(ax1,custommap(20,[flipud(negposc(7:end,:));drywetc(7:end,:)])); % GROOT's skill colormap (runverif_statsing.m line 1499)
            caxis(ax1,[-20 20]) % fixed RP grid range (spec Section 7)
            if tmpsingle==1;cl=colorbar(ax1,'Location','southoutside');else;cl=colorbar(ax1);end % horizontal colorbar below the single-level row (too short for a vertical one)
            set(cl,'ticks',-20:4:20,'fontsize',14)
            cl.Label.String=['% skill over ',identexpshort{identref},' (number of obs)'];cl.Label.FontSize=14;
            set(gca,'xtick',1:3,'xticklabel',[],'fontsize',14)
            set(gca,'Color','w')
            if tmpsingle==1
                set(gca,'ytick',1,'yticklabel',{'Single Level'})
            else
                tmpe=tmpedges(tmprows(1):tmprows(end)+1);tmpyt=find(mod(tmpe,100)==0); % layer edges, labeled every 100 hPa
                set(gca,'ytick',tmpyt-.5,'yticklabel',cellstr(num2str(tmpe(tmpyt)')))
                ylabel('Pressure (hPa)','fontsize',14)
            end
            box on
            set(gca,'Layer','top');set(gca,'LineWidth',1);
            set(gcf, 'InvertHardcopy', 'off')
            set(gcf,'Units','inches');
            screenposition = get(gcf,'Position');
            set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
            set(gcf, 'InvertHardcopy', 'off')
            if sum(nc(:))==0;text(ax1,0.98,0.05,'Not Enough Data','HorizontalAlignment','right','VerticalAlignment','top','BackgroundColor','w','EdgeColor','k','fontsize',12,'units','normalized');end
            set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, .72, 0.96]); % maximize figure window
            if tmpsingle==1
                % Single level: the row is as tall as the All row on multi-level figures (5% of the figure height) and the figure is cut to fit;
                % same width and column widths; the header keeps its distance above the grid (pixels)
                drawnow;tmpfp=getpixelposition(hfig);tmprow=.05*tmpfp(4);tmpgrid=.62*tmpfp(4); % All row and multi-level grid heights (pixels)
                set(hfig,'Units','pixels');tmpo=get(hfig,'OuterPosition');set(hfig,'OuterPosition',[tmpo(1) tmpo(2) tmpo(3) tmpo(4)-tmpfp(4)+285+tmprow]);drawnow % shorter figure (setting Position is ignored until the window is drawn)
                tmpfp=getpixelposition(hfig);
                set(ax1,'Units','pixels','Position',[.15*tmpfp(3) 200 .55*tmpfp(3) tmprow]);
                set(cl,'Units','pixels','Position',[.15*tmpfp(3) 70 .55*tmpfp(3) 15]);
                tmpf=tmpgrid/tmprow;
                tmpax=ax1;
            else
                % All row: all layers together, one cell per distance bin, below the grid
                set(ax1,'position',[.15 .27 .55 .62])
                ax2=axes('position',[.15 .17 .55 .05]);
                imagesc(ax2,impall','AlphaData',~isnan(impall'))
                hold(ax2,'on');for m=1:2;plot(ax2,[m+.5 m+.5],[.5 1.5],'k','linewidth',.5);end;hold(ax2,'off')
                for m=1:3
                    if nall(m,1)>0;if abs(impall(m))>20/2;tmpcol='w';else;tmpcol='k';end;text(ax2,m,1,['\bf',num2str(round(impall(m))),'%'],'HorizontalAlignment','center','VerticalAlignment','middle','fontsize',11,'color',tmpcol,'interpreter','tex');end
                end
                colormap(ax2,custommap(20,[flipud(negposc(7:end,:));drywetc(7:end,:)]));caxis(ax2,[-20 20])
                set(ax2,'ytick',1,'yticklabel',{'\bf All'},'fontsize',14,'Color','w');box(ax2,'on');set(ax2,'Layer','top','LineWidth',1)
                tmpf=1;
                tmpax=ax2;
            end
            % Header lines at 1.105 and 1.06 of the multi-level grid height, scaled by tmpf on the short single-level figure (same distance above the grid in pixels)
            if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='u/v ';else;tmpwind='';end % winds: u and v pooled, named in the title
            h1=text(ax1,0,1+.105*tmpf,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'O$\mathbf{-}$B RMS Skill}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized');
            h2=text(ax1,0,1+.06*tmpf,['\textbf{CYCLES: ',num2str(size(tmpcyc{1},1)),'/',num2str(size(identinittimesunique,1)),' $\mid$ Matched}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
            htc=text(ax1,1,1+.06*tmpf,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized');
            set(tmpax,'xtick',1:3,'xticklabel',{[tmpdlabel{1},'\newline(N=',num2str(nall(1,1)),')'],[tmpdlabel{2},'\newline(N=',num2str(nall(2,1)),')'],[tmpdlabel{3},'\newline(N=',num2str(nall(3,1)),')']},'fontsize',14) % distance bin and its matched N
            xlabel(tmpax,'Distance from Storm Center','fontsize',14)
            % Experiment top right on header line 1, above the TC; checks once the axes have their final size (text widths are fixed in points)
            drawnow;hexp=text(ax1,1,1+.105*tmpf,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized');
            % Title: if it runs into the experiment name, its font steps down from 14 pt by half points until it clears, not below 10 pt
            e1=get(h1,'Extent');e3=get(hexp,'Extent');tmpfs=14;while e1(1)+e1(3)>e3(1)-.01 && tmpfs>10;tmpfs=tmpfs-.5;set(h1,'fontsize',tmpfs);e1=get(h1,'Extent');end
            if tmpfs<14;fprintf('obsdiag plot 7: %s %s: title shrunk to %.1f pt to clear the experiment name\n',identconvobslegend{filetype},identexpshort{j},tmpfs);end
            if e1(1)+e1(3)>e3(1)-.01;fprintf('obsdiag plot 7 warning: %s %s: the title runs into the experiment name\n',identconvobslegend{filetype},identexpshort{j});end
            e2=get(h2,'Extent');etc=get(htc,'Extent');if e2(1)+e2(3)>etc(1)-.01;fprintf('obsdiag plot 7 warning: %s %s: the TC name runs into header line 2\n',identconvobslegend{filetype},identexpshort{j});end
            tmpfp=getpixelposition(hfig);tmppp=getpixelposition(ax1);e1=get(h1,'Extent');if tmppp(1)+(e1(1)+e1(3))*tmppp(3)>tmpfp(3);fprintf('obsdiag plot 7 warning: %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},identexpshort{j});end
            tmpaxes=findobj(hfig,'Type','axes');for k=1:numel(tmpaxes);if isprop(tmpaxes(k),'Toolbar');tmpaxes(k).Toolbar.Visible='off';end;end % no axes toolbar in the saved figure (plotting can bring it back)
            ht=text(tmpax,1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
            filename=[identtrackint,'/',identn,'_convrpgrid_',identexpshort{j},'_',erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
            close all
        end
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 8: Experiment Comparison, O-B and O-A RMS (8a) and Bias (8b): ASM | Matched | Matched + REJ %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot8=1
    tmpsample={'ASM','Matched','Matched\newline+ REJ'}; % x groups: O-B (1-3) and O-A (4-6), each ASM | Matched | Matched + REJ
    for filetype=1:size(identconvid_filename,1)
        if strcmp(obsdiagvar{filetype},'airTemperature');tmpunits='K';
        elseif strcmp(obsdiagvar{filetype},'specificHumidity');tmpunits='g/kg';
        elseif strcmp(obsdiagvar{filetype},'stationPressure');tmpunits='hPa';
        elseif strcmp(obsdiagvar{filetype},'windEastward');tmpunits='m/s';
        elseif strcmp(obsdiagvar{filetype},'radialVelocity');tmpunits='m/s';
        else;tmpunits=obsdiagvar{filetype};end
        % Per run and sample: RMS and bias of O-B and O-A (u and v pooled for winds) and N (ob locations)
        % ASM = QC 0 only, in every run (a run with none: no bar, N 0); Matched = QC 0/1 in every run; Matched + REJ = QC 0/1/19 (gross check) in every run
        clear rms bias nsam
        tmpcyc=[];
        for j=1:size(identexpshort,1)
            d=double(obsdiagall{j}{filetype});
            for tmps=1:3
                if tmps==1;tmpsel=d(:,6)==0;tmpcyc=[tmpcyc;d(tmpsel,15)];elseif tmps==2;tmpsel=obsdiagmatch{j}{filetype}(:,1);else;tmpsel=obsdiagmatch{j}{filetype}(:,2);end
                if strcmp(obsdiagvar{filetype},'windEastward')
                    tmpob=[d(tmpsel,7);d(tmpsel,10)];tmpoa=[d(tmpsel,8);d(tmpsel,11)];
                else
                    tmpob=d(tmpsel,7);tmpoa=d(tmpsel,8);
                end
                tmpok=~isnan(tmpob) & ~isnan(tmpoa);
                nsam(tmps,j)=sum(tmpsel);
                if sum(tmpok)>0
                    rms(tmps,j)=sqrt(mean(tmpob(tmpok).^2));rms(tmps+3,j)=sqrt(mean(tmpoa(tmpok).^2));
                    bias(tmps,j)=mean(tmpob(tmpok));bias(tmps+3,j)=mean(tmpoa(tmpok));
                else
                    rms([tmps tmps+3],j)=NaN;bias([tmps tmps+3],j)=NaN;
                end
            end
        end
        tmpw=.8/size(identexpshort,1); % bar width; each group's bars span 0.8
        for tmpstat=1:2 % 8a RMS, 8b bias
            if tmpstat==1;tmpval=rms;tmpword='RMS';tmpfile='_convexpcomprms_';else;tmpval=bias;tmpword='Bias';tmpfile='_convexpcompbias_';end
            tmpx=tmpval(~isnan(tmpval));
            if isempty(tmpx);tmpylim=[0 1];elseif tmpstat==1;tmpylim=[0 1.3*max(tmpx)];else;tmpylim=[-1.3 1.3]*max(max(abs(tmpx)),.01);end % headroom for the O-B / O-A labels
            spPos=[0.11 0.13+.05 0.75 0.75-.05]; % as plots 4 and 6 and runverif_statsing.m (MAE and histogram plots)
            set(0,'defaultfigurecolor',[1 1 1]) % figure background color
            hfig=figure;
            set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, 1, 0.96]); % maximize figure window
            ax1=subplot(3,4,[1:8]);
            hold on
            clear l
            for j=1:size(identexpshort,1)
                l(j)=bar((1:6)-.4+(j-.5)*tmpw,tmpval(:,j),tmpw,'FaceColor',identexpcolors(j,:),'EdgeColor','k','LineWidth',.5);
            end
            if tmpstat==2;plot([.5 6.5],[0 0],'k','linewidth',1.5);end
            plot([3.5 3.5],tmpylim,'--k','linewidth',1) % O-B | O-A
            hold off
            xlim([.5 6.5]);ylim(tmpylim)
            set(gca,'xtick',1:6,'xticklabel',[tmpsample tmpsample],'TickLength',[0 0])
            ylabel(['Innovation ',tmpword,' (',tmpunits,')'],'fontsize',14)
            set(gca,'fontsize',14) % 14 pt, not GROOT's MAE 20 pt: at 20 pt "Matched + REJ" does not fit
            ax1.XAxis.FontSize=12; % x group labels
            grid on
            set(gca,'XGrid','off','gridcolor','k','gridalpha',.15)
            set(gca,'Color',[.9 .9 .9])
            box on
            set(gca,'Layer','bottom');set(gca,'LineWidth',1); % grid behind the bars
            set(gca,'plotboxaspectratio',[1 1 1])
            text(.25,.98,'\textbf{O$\mathbf{-}$B}','HorizontalAlignment','center','VerticalAlignment','top','fontsize',14,'interpreter','latex','units','normalized') % centered in its half (x .5-3.5)
            text(.75,.98,'\textbf{O$\mathbf{-}$A}','HorizontalAlignment','center','VerticalAlignment','top','fontsize',14,'interpreter','latex','units','normalized') % centered in its half (x 3.5-6.5)
            if sum(nsam(:))==0;text(0.98,0.05,'Not Enough Data','HorizontalAlignment','right','VerticalAlignment','top','BackgroundColor','w','EdgeColor','k','fontsize',12,'units','normalized');end
            set(gcf, 'InvertHardcopy', 'off')
            set(gcf,'Units','inches');
            screenposition = get(gcf,'Position');
            set(gcf,'PaperPosition',[0 0 screenposition(4) screenposition(4)],'PaperSize',[screenposition(4) screenposition(4)]);
            set(gcf, 'InvertHardcopy', 'off')
            if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='u/v ';else;tmpwind='';end % winds: u and v pooled, named in the title
            h1=text(0,1.085,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'Innovation ',tmpword,' by Sample}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized'); % header lines as plots 4 and 6
            h2=text(0,1.045,['\textbf{CYCLES: ',num2str(size(unique(tmpcyc),1)),'/',num2str(size(identinittimesunique,1)),'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
            htc=text(1,1.045,['\textbf{',upper(identhwrf(end-2:end)),' (',identn(1:end-5),')}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color','k','units','normalized');
            set(gca,'position',[spPos(1)+.02 spPos(2)+.05 spPos(3) spPos(4)]) % size and aspect ratio as plots 4 and 6 (GROOT's MAE plots)
            set(gcf, 'Units', 'Normalized', 'OuterPosition', [0, 0.04, .72, 0.96]); % maximize figure window
            % The square plot box inside the axes position (pixels), for the N stacks and edge checks
            drawnow;tmpfp=getpixelposition(hfig);tmppp=getpixelposition(ax1);tmpsz=min(tmppp(3:4));tmpbx=tmppp(1)+(tmppp(3)-tmpsz)/2;tmpby=tmppp(2)+(tmppp(4)-tmpsz)/2;
            % N under each group, one line per run in its color (an empty x-axis label marks where the tick labels end); no legend: each N row is labeled with its run at the left end of the row, in the run's color
            xl=xlabel(' ','fontsize',14);xl.Units='normalized';e=get(xl,'Extent');
            tmpoff=false;
            for tmpg=1:6
                tmpstr={};
                for j=1:size(identexpshort,1);tmpstr{j}=['\color[rgb]{',num2str(identexpcolors(j,:),'%.3f,%.3f,%.3f'),'}',num2str(nsam(mod(tmpg-1,3)+1,j))];end
                tn=text(ax1,(tmpg-.5)/6,e(2)+e(4),tmpstr,'HorizontalAlignment','center','VerticalAlignment','top','fontsize',8,'interpreter','tex','units','normalized');
                en=get(tn,'Extent');if tmpby+en(2)*tmpsz<0;tmpoff=true;end
            end
            tmpstr={};
            for j=1:size(identexpshort,1);tmpstr{j}=['\color[rgb]{',num2str(identexpcolors(j,:),'%.3f,%.3f,%.3f'),'}',identexpshort{j}];end
            tn=text(ax1,0,e(2)+e(4),tmpstr,'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'interpreter','tex','units','normalized'); % run names, right-aligned at the plot's left edge, one per N row
            en=get(tn,'Extent');if tmpbx+en(1)*tmpsz<0;tmpoff=true;end
            if tmpoff;fprintf('obsdiag plot 8 warning: %s %s, %d runs: the N rows or run names run off the figure\n',identconvobslegend{filetype},tmpword,size(identexpshort,1));end
            e1=get(h1,'Extent');if tmpbx+(e1(1)+e1(3))*tmpsz>tmpfp(3);fprintf('obsdiag plot 8 warning: %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},tmpword);end
            e2=get(h2,'Extent');etc=get(htc,'Extent');if e2(1)+e2(3)>etc(1)-.01;fprintf('obsdiag plot 8 warning: %s %s: the TC name runs into header line 2\n',identconvobslegend{filetype},tmpword);end
            tmpaxes=findobj(hfig,'Type','axes');for k=1:numel(tmpaxes);if isprop(tmpaxes(k),'Toolbar');tmpaxes(k).Toolbar.Visible='off';end;end % no axes toolbar in the saved figure (plotting can bring it back)
            ht=text(ax1,1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
            filename=[identtrackint,'/',identn,tmpfile,erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
            close all
        end
    end
end
end
