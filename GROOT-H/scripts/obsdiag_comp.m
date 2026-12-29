function obsdiag_comp(stormsdone,yearsdone)
% SDD addition (obs-space diagnostics): composites over every TC of the GROOT run (plot 2, status bars with bars = TCs;
% plot 4, histogram; plot 6, profiles; plot 7, RP grid; plot 8, experiment comparison).
% Run from the GROOT-H folder: reads the namelist from startverif.mat, like runverif_convcomp.m.
% stormsdone, yearsdone: the run's TCs, as in runverif.m (e.g., {'melissa13l'}, ['2025']). The TC list comes from the
% current run, not from whatever files exist. Loads each TC's RESULTS/<identfold>VERIFICATION/OBSDIAG/<STORM><YY>_obsdiag.mat
% (written by obsdiag_tc) and stops if a file is missing or was built from other experiments or obs types.
% Each TC's tables are stacked; cycle numbers (column 15, and column 1 of obsdiagqc) are offset so every TC's cycles stay distinct.
% Matched obs are those matched within each TC (obsdiag_tc). Statistics pool every ob of every TC (composites weight by ob).
% Figures go to RESULTS/<identfold>VERIFICATION/OBSDIAG/COMP_<name>.eps (never VERIFICATION/OBS/, where runverif_convcomp.m
% loads every *<year>_*.mat); same names as the per-TC figures with COMP in place of the storm.
% One TC: no composites, as runverif.m line 1685.

if size(stormsdone,2)<2;fprintf('obsdiag_comp: only one TC, no composites\n');return;end
load('startverif.mat','identgroot','identout','identfold','identexpshort','identexpcolors','identeps','identdasystem','identconvobstype','identconvobssubtype','identsubtypekeep','identconvid_filename','identconvobscolors','identconvobslegend');
tmp=who('-file','startverif.mat');
if any(strcmp(tmp,'identexpsigimpshort'));load('startverif.mat','identexpsigimpshort');else;identexpsigimpshort=identexpshort{1};end % reference run for % skill (GROOT's baseline)
identn='COMP'; % file name prefix, as GROOT's COMP_ composite files
identtrackint=[identout,'RESULTS/',identfold,'VERIFICATION/OBSDIAG'];
for filetype=1:size(identconvid_filename,1) % file id for the titles: the type-and-variable tail of the entry's file name (e.g., 136t, 236, 993); the type number if the name has no such tail (as obsdiag_tc)
    tmpfid=identconvid_filename{filetype};tmpk=strfind(tmpfid,'_');if isempty(tmpk)==0;tmpfid=tmpfid(tmpk(end)+1:end);end
    if isempty(regexp(tmpfid,'^\d+[a-zA-Z]*$','once'));tmpfid=num2str(identconvobstype(filetype));end
    obsdiagid{filetype}=tmpfid;
end

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Load the TCs' tables (TC order and labels as runverif_convcomp.m) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for compload=1
    clear tmpid tmpnm
    for i=1:size(stormsdone,2)
        tmpidid=stormsdone{i};
        tmpid(i,:)=tmpidid(end-2:end-1);
        tmpnm{i}=[tmpidid(end-2:end),' (',upper(tmpidid(1)),tmpidid(2:end-3),')'];
    end
    tmpid=str2num(tmpid);
    if size(yearsdone,1)==1;tmpyrid=[str2num(yearsdone)' tmpid];else;tmpyrid=[str2num(yearsdone) tmpid];end
    [a_sorted,a_order]=sortrows(tmpyrid,[1,2]);
    tmpnm=tmpnm(a_order); % TCs sorted by year, then storm number
    % Header phrase "TCS: n(year) | ...", as runverif_convcomp.m lines 120-129
    tmpuv=unique(a_sorted(:,1))';tmpn=histc(a_sorted(:,1)',tmpuv);
    if size(tmpuv,2)>5;tmptcs=[num2str(sum(tmpn)),' $\mid$ YEARS: ',num2str(size(tmpuv,2))];else;tmptcs='';
    for tmpdr=1:length(tmpn)
        if tmpdr==length(tmpn)
            tmptcs=[tmptcs,num2str(tmpn(tmpdr)),'(',num2str(tmpuv(tmpdr)),')'];
        else
            tmptcs=[tmptcs,num2str(tmpn(tmpdr)),'(',num2str(tmpuv(tmpdr)),') $\mid$ '];
        end
    end;end
    obsdiagall=cell(1,size(identexpshort,1));obsdiagmatch=cell(1,size(identexpshort,1));obsdiagqc=cell(1,size(identexpshort,1));obsdiagfile=cell(1,size(identexpshort,1));
    obsdiagvar=cell(1,size(identconvid_filename,1));identinittimesunique=[];tccycle=[];
    for k=1:size(a_order,1)
        i=a_order(k);
        filename=[identout,'RESULTS/',identfold,'VERIFICATION/OBSDIAG/',upper(stormsdone{i}),yearsdone(i,3:4),'_obsdiag.mat'];
        if exist(filename,'file')==0;error(['obsdiag_comp: no ',filename,' (obsdiag_tc makes it for each TC)']);end
        tc=load(filename);
        if ~isequal(tc.identexpshort,identexpshort) || ~isequal(tc.identconvobstype,identconvobstype) || ~isequal(tc.identconvobssubtype,identconvobssubtype) || ~isequal(tc.identconvid_filename,identconvid_filename) || ~isequal(tc.identconvobslegend,identconvobslegend)
            error(['obsdiag_comp: ',filename,' was built from other experiments or obs types than the current namelist; rerun obsdiag_tc for this TC'])
        end
        tmpoff=size(identinittimesunique,1); % cycles already stacked
        for j=1:size(identexpshort,1)
            for filetype=1:size(identconvid_filename,1)
                if k==1;obsdiagall{j}{filetype}=zeros(0,size(tc.obsdiagall{j}{filetype},2),'single');obsdiagmatch{j}{filetype}=false(0,2);obsdiagqc{j}{filetype}=zeros(0,3);end
                d=tc.obsdiagall{j}{filetype};d(:,15)=d(:,15)+tmpoff;
                obsdiagall{j}{filetype}=[obsdiagall{j}{filetype};d];
                obsdiagmatch{j}{filetype}=[obsdiagmatch{j}{filetype};tc.obsdiagmatch{j}{filetype}];
                q=tc.obsdiagqc{j}{filetype};q(:,1)=q(:,1)+tmpoff;
                obsdiagqc{j}{filetype}=[obsdiagqc{j}{filetype};q];
            end
            obsdiagfile{j}=[obsdiagfile{j};tc.obsdiagfile{j}];
        end
        for filetype=1:size(identconvid_filename,1)
            if isempty(obsdiagvar{filetype})==1;obsdiagvar{filetype}=tc.obsdiagvar{filetype};elseif isempty(tc.obsdiagvar{filetype})==0 && strcmp(obsdiagvar{filetype},tc.obsdiagvar{filetype})==0;error(['obsdiag_comp: ',identconvobslegend{filetype},' holds ',tc.obsdiagvar{filetype},' in ',filename,' but ',obsdiagvar{filetype},' in an earlier TC']);end
        end
        identinittimesunique=[identinittimesunique;tc.identinittimesunique];
        tccycle=[tccycle;repmat(k,size(tc.identinittimesunique,1),1)]; % TC (in sorted order) of each stacked cycle
        fprintf('obsdiag_comp: %s, %d cycles\n',tmpnm{k},size(tc.identinittimesunique,1));
    end
    % Cycles with ASM (QC 0) obs in any run, per TC and obs type (in the log only; header line 2 gives the TCs, not the cycles)
    for filetype=1:size(identconvid_filename,1)
        tmpphrase='';
        for k=1:size(tmpnm,2)
            tmpcyc=[];for j=1:size(identexpshort,1);q=obsdiagqc{j}{filetype};tmpcyc=[tmpcyc;q(q(:,2)==0 & ismember(q(:,1),find(tccycle==k)),1)];end
            tmpphrase=[tmpphrase,' ',tmpnm{k},' ',num2str(size(unique(tmpcyc),1)),'/',num2str(sum(tccycle==k)),';'];
        end
        fprintf('obsdiag_comp: %s (%s), cycles with ASM obs:%s\n',identconvobslegend{filetype},obsdiagid{filetype},tmpphrase(1:end-1));
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 2: Observation Status Bars (bars = TCs, each totaling its cycles) %%
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
for plot2=1
    identstatusflag=[0 1 16 19 12]; % ASM, MON, REJ: thinned, REJ: gross check, REJ: out of bounds or domain (UFO QCflags.h); any other flag is REJ: other
    identstatusname={'ASM','MON','REJ: thinned','REJ: gross','REJ: OOB \mid domain','REJ: other'};
    identstatuscolors=[33 94 33;91 169 214;242 197 162;224 125 59;176 60 46;110 42 31]/255; % ASM green, MON blue, REJ in one warm color family
    identrejcolor=mean(identstatuscolors(4:6,:),1); % REJ % at the bar end: one mid red blended from the REJ colors
    for j=1:size(identexpshort,1)
        for filetype=1:size(identconvid_filename,1)
            q=obsdiagqc{j}{filetype};
            obsstatus=zeros(size(tmpnm,2),6);
            for identloop=1:size(tmpnm,2) % TCs, in GROOT's order
                for k=1:5
                    obsstatus(identloop,k)=sum(q(ismember(q(:,1),find(tccycle==identloop)) & q(:,2)==identstatusflag(k),3));
                end
                obsstatus(identloop,6)=sum(q(ismember(q(:,1),find(tccycle==identloop)) & ~ismember(q(:,2),identstatusflag),3));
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
            set(gca,'fontsize',14)
            box on
            hold on
            xstart=1;
            ylim([xstart-1 size(tmpnm,2)+1]) % half a bar of padding above the first bar and below the last
            set(gca,'ytick',1:size(tmpnm,2),'yticklabel',tmpnm) % TC labels as runverif_convcomp.m
            set(gca,'xtick',0:10:100)
            xlim([0 101]) % reset at the end to just past the widest bar-end label
            % Bar-end labels, one line: N=... | % ASM / MON / REJ, each % in its group's color; "0 obs" and "no file"
            hlab=gobjects(0);
            for identloop=1:size(tmpnm,2)
                if sum(obsdiagfile{j}(tccycle==identloop,filetype))==0 % no file at any of the TC's cycles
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
            h1=text(0,1.073,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') Observation Status}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized');
            h2=text(0,1.039,['\textbf{TCS: ',tmptcs,' $\mid$ N=',num2str(sum(nobs)),'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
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
            % Experiment on header line 2 at the right, as runverif_convcomp.m line 132
            drawnow;hexp=text(1,1.039,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized');
            e1=get(h1,'Extent');e2=get(h2,'Extent');e3=get(hexp,'Extent');if e2(1)+e2(3)>e3(1);fprintf('obsdiag plot 2 warning: %s %s: header line 2 runs into the experiment name\n',identconvobslegend{filetype},identexpshort{j});end
            if pos(1)+(e1(1)+e1(3))*pos(3)>1;fprintf('obsdiag plot 2 warning: %s %s: the title runs past the figure''s right edge\n',identconvobslegend{filetype},identexpshort{j});end
            axes(ax1);ht=text(1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
            filename=[identtrackint,'/',identn,'_convstatus_',identexpshort{j},'_',erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
            close all
        end
    end
end
%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% %%
%% Plot 4: O-B vs O-A Histogram, one per experiment (all TCs and cycles together) %%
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
            for tmpcyc=0 % composite: all TCs and cycles together (no per-cycle figures)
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
                if strcmp(obsdiagvar{filetype},'windEastward');tmpwind='Wind Speed ';else;tmpwind='';end % winds: wind speed
                h1=text(0,1.085,['\textbf{',identconvobslegend{filetype},' (',obsdiagid{filetype},') ',tmpwind,'Innovations}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','units','normalized'); % title at 1.065 as runverif_statsing.m's histograms (lines 21187-21195); line 2 left at 1.027 in 10 pt, right at 1.03 in 14 pt as runverif_convcomp.m lines 130-132
                tmpphrase=['TCS: ',tmptcs];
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
                % Experiment on header line 2 at the right, as runverif_convcomp.m line 132
                drawnow;hexp=text(1,1.045,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized');
                e1=get(h1,'Extent');e2=get(h2,'Extent');e3=get(hexp,'Extent');if e2(1)+e2(3)>e3(1);fprintf('obsdiag plot 4 warning: %s %s: header line 2 runs into the experiment name\n',identconvobslegend{filetype},identexpshort{j});end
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
                h2=text(0,1.045,['\textbf{TCS: ',tmptcs,' $\mid$ ',tmptitle,'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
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
            h2=text(ax1,0,1+.06*tmpf,['\textbf{TCS: ',tmptcs,' $\mid$ Matched}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
            set(tmpax,'xtick',1:3,'xticklabel',{[tmpdlabel{1},'\newline(N=',num2str(nall(1,1)),')'],[tmpdlabel{2},'\newline(N=',num2str(nall(2,1)),')'],[tmpdlabel{3},'\newline(N=',num2str(nall(3,1)),')']},'fontsize',14) % distance bin and its matched N
            xlabel(tmpax,'Distance from Storm Center','fontsize',14)
            % Experiment on header line 2 at the right, as runverif_convcomp.m line 132
            drawnow;hexp=text(ax1,1,1+.06*tmpf,['\textbf{',identexpshort{j},'}'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',14,'fontweight','bold','interpreter','latex','color',identexpcolors(j,:),'units','normalized');
            e1=get(h1,'Extent');e2=get(h2,'Extent');e3=get(hexp,'Extent');if e2(1)+e2(3)>e3(1);fprintf('obsdiag plot 7 warning: %s %s: header line 2 runs into the experiment name\n',identconvobslegend{filetype},identexpshort{j});end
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
            h2=text(0,1.045,['\textbf{TCS: ',tmptcs,'}'],'HorizontalAlignment','left','VerticalAlignment','top','fontsize',10,'fontweight','bold','interpreter','latex','units','normalized');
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
            tmpaxes=findobj(hfig,'Type','axes');for k=1:numel(tmpaxes);if isprop(tmpaxes(k),'Toolbar');tmpaxes(k).Toolbar.Visible='off';end;end % no axes toolbar in the saved figure (plotting can bring it back)
            ht=text(ax1,1,0,['Plot generated using GROOT'],'HorizontalAlignment','right','VerticalAlignment','top','fontsize',8,'fontweight','bold','interpreter','latex','color','k','units','normalized');f = getframe(hfig);
            filename=[identtrackint,'/',identn,tmpfile,erase(erase(identconvobslegend{filetype}," "),"-")];if identeps==1;set(gcf,'PaperPositionMode','auto');print([filename,'.eps'],'-depsc','-r0');else;imwrite(f.cdata,[filename,'.png'],'png');end;
            close all
        end
    end
end
end
