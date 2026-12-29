function [obstype,subtype,lat,lon,pres,dhr,useflag,qcflag,obsval,omb,oma,err,varname]=readjedidiag(filename,cycle)
% SDD addition: read one HAFS+JEDI (IODA) conventional diag file and return the
% same fields runverif_convsing.m reads from a GSI diag, in GSI units/conventions:
%   obstype  - obs type (e.g., 236), from ObsType/<var>
%   subtype  - zeros (JEDI diags carry no subtype)
%   lat, lon - degrees (lon is -180..180, which the existing lon lines handle)
%   pres     - hPa (JEDI stores Pa). TDR has no pressure, only height (m), so it
%              is converted with the standard atmosphere (approximate in a TC).
%   dhr      - hours from the cycle, from MetaData/dateTime. Not timeOffset: its
%              units differ by obs type (HDOB seconds, dropsondes hours).
%   useflag  - 1 = assimilated, -1 = not (GSI Analysis_Use_Flag convention);
%              JEDI final QC flag 0 -> 1, anything else (passive 1, rejected) -> -1
% <var> is the file's own simulated variable (e.g., windEastward), taken from the
% last EffectiveQC group (the final outer loop).
% cycle (optional) - 'YYYYMMDDHH'; by default read from a file name ending
%                    in .YYYYMMDDHH.nc4 (as the retrieval scripts name them).
% SDD addition (obs-space diagnostics): outputs 8-12 are read only when asked for,
% so calls asking for the first 7 are unchanged. File units (no conversions).
%   qcflag   - final JEDI QC flag (0 pass, 1 passive, 12 bounds/domain, 16 thinned,
%              19 gross check, ...; see UFO QCflags.h)
%   obsval   - observation value (ObsValue)
%   omb, oma - O-B (ombg) and O-A (oman)
%   err      - final obs error (last EffectiveError group); missing for rejected obs
% Winds: var is windEastward (u), so useflag and qcflag come from u, and
% outputs 9-12 have two columns, [u v] (0 rows, 2 columns for an empty file).
% Outputs 9-12: NaN where missing (not finite, or at least as large as the
% variable's own _FillValue in the file).
%   varname  - the file's variable (e.g., airTemperature; windEastward for winds)

if nargin<2
   tok=regexp(filename,'\.(\d{10})\.nc4$','tokens','once');
   if isempty(tok);error('readjedidiag: no YYYYMMDDHH in %s; pass the cycle',filename);end
   cycle=tok{1};
end

info=ncinfo(filename);
gnames={info.Groups.Name};
qcg=gnames(~cellfun(@isempty,regexp(gnames,'^EffectiveQC\d+$')));
if isempty(qcg);error('readjedidiag: no EffectiveQC group in %s',filename);end
[~,k]=max(cellfun(@(s) str2double(s(12:end)),qcg));qcg=qcg{k};
vars={info.Groups(strcmp(gnames,qcg)).Variables.Name};
if any(strcmp(vars,'windEastward'));var='windEastward';else;var=vars{1};end % by name: hiamv lists windDirection first

qc=ncread(filename,['/',qcg,'/',var]);
useflag=-ones(size(qc),'single');useflag(qc==0)=1;
obstype=single(ncread(filename,['/ObsType/',var]));
subtype=zeros(size(obstype),'single');
lat=ncread(filename,'/MetaData/latitude');
lon=ncread(filename,'/MetaData/longitude');

metavars={info.Groups(strcmp(gnames,'MetaData')).Variables.Name};
if any(strcmp(metavars,'pressure'))
   pres=ncread(filename,'/MetaData/pressure')./100;
else
   z=double(ncread(filename,'/MetaData/height'));
   pres=1013.25.*(1-2.25577e-5.*z).^5.25588;   % standard atmosphere, hPa
end

t0=posixtime(datetime(cycle,'InputFormat','yyyyMMddHH','TimeZone','UTC'));
dhr=(double(ncread(filename,'/MetaData/dateTime'))-t0)./3600;

if nargout>7
   qcflag=single(qc);
   if strcmp(var,'windEastward');v={'windEastward','windNorthward'};else;v={var};end
   eg=gnames(~cellfun(@isempty,regexp(gnames,'^EffectiveError\d+$')));
   if isempty(eg);error('readjedidiag: no EffectiveError group in %s',filename);end
   [~,k]=max(cellfun(@(s) str2double(s(15:end)),eg));eg=eg{k};
   g={'ObsValue','ombg','oman',eg};
   out=cell(1,4);
   for gg=1:4
      out{gg}=zeros(numel(qc),size(v,2),'single');
      for vv=1:size(v,2)
         x=double(ncread(filename,['/',g{gg},'/',v{vv}]));
         fv=abs(double(ncreadatt(filename,['/',g{gg},'/',v{vv}],'_FillValue')));
         x(~isfinite(x) | abs(x)>=fv)=NaN;   % missing; ncread misses e.g. 3.37e38 and -Inf (synop/ship QC 12)
         out{gg}(:,vv)=single(x(:));
      end
   end
   obsval=out{1};omb=out{2};oma=out{3};err=out{4};
end
if nargout>12;varname=var;end
end
