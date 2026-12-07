function [obstype,subtype,lat,lon,pres,dhr,useflag]=readjedidiag(filename,cycle)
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
var=info.Groups(strcmp(gnames,qcg)).Variables(1).Name;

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
end
