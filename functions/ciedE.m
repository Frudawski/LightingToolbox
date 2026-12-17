% Calculates the colour difference according to CIEDE2000.
%
% usage:
% dE = ciedE(Lab1,Lab2)
% dE = ciedE(Lab1,Lab2,k)
%
% Lab1 = CIELAB colour coordinates [L* a* b*]
% Lab2 = CIELAB colour coordinates [L* a* b*]
% k    = parametric factors [kL kC kH] (default: [1 1 1])
%        kL = lightness, kC = chroma, kH = hue
% dE   = resulting CIEDE2000 colour difference (Nx1)
%
% Lab1, Lab2 and k may be 1x3 vectors or Nx3 matrices.
% Each single row is used for all N calculations.
% All matrices with more than one row must have the same number of rows.
% All parametric factors must be real, finite and positive.
%
% All angular calculations are performed in radians.
%
% example:
% Lab1 = [49 0 0];
% Lab2 = [51 0 0];
% k = [1 1 1; 2 1 1];
% dE = ciedE(Lab1,Lab2,k)
%
% References:
% ISO/CIE 11664-6:2022
% Colorimetry - Part 6: CIEDE2000 colour-difference formula.
%
% Sharma, G., Wu, W., Dalal, E. N. (2005):
% The CIEDE2000 Color-Difference Formula:
% Implementation Notes, Supplementary Test Data,
% and Mathematical Observations.
% doi: 10.1002/col.20070
%
% Sharma, G., Wu, W., Dalal, E. N., Celik, M. U. (2004):
% Mathematical Discontinuities in CIEDE2000
% Color Difference Computations.
%
% Author: Frederic Rudawski
% Date: 15.12.2026
% Modified: 17.12.2026

function dE = ciedE(Lab1,Lab2,k)

% default parameters
narginchk(2,3);
if nargin<3
    k = [1 1 1];
end

% check input variables
validateattributes(Lab1,{'numeric'},{'real','finite','2d','ncols',3,'nonempty'},mfilename,'Lab1');
validateattributes(Lab2,{'numeric'},{'real','finite','2d','ncols',3,'nonempty'},mfilename,'Lab2');
validateattributes(k,{'numeric'},{'real','finite','2d','ncols',3,'nonempty','positive'},mfilename,'k');

Lab1 = double(Lab1);
Lab2 = double(Lab2);
k = double(k);

% adjust dimensions
n = [size(Lab1,1) size(Lab2,1) size(k,1)];
N = max(n);
if any(n~=1 & n~=N)
    error('ciedE:Dimensions','Lab1, Lab2 and k must each have one row or N rows.')
end

if n(1)==1 && N>1
    Lab1 = repmat(Lab1,N,1);
end
if n(2)==1 && N>1
    Lab2 = repmat(Lab2,N,1);
end

% parametric factors
kL = k(:,1);
kC = k(:,2);
kH = k(:,3);

% CIELAB colour coordinates
L1 = Lab1(:,1);
a1 = Lab1(:,2);
b1 = Lab1(:,3);

L2 = Lab2(:,1);
a2 = Lab2(:,2);
b2 = Lab2(:,3);

% calculate chroma
C1 = hypot(a1,b1);
C2 = hypot(a2,b2);

% mean chroma
C = (C1+C2)./2;

% chroma compensation factor
G = 0.5.*(1-sqrt(C.^7./(C.^7+25^7)));

% adjusted a* coordinates
a1p = (1+G).*a1;
a2p = (1+G).*a2;

% adjusted chroma
C1p = hypot(a1p,b1);
C2p = hypot(a2p,b2);

% adjusted hue angles in radians
h1p = atan2(b1,a1p);
h2p = atan2(b2,a2p);

% adjust hue angles to the interval [0,2*pi)
ind = h1p<0;
h1p(ind) = h1p(ind)+2*pi;

ind = h2p<0;
h2p(ind) = h2p(ind)+2*pi;

% hue angles of achromatic colours
h1p(C1p==0) = 0;
h2p(C2p==0) = 0;

% lightness difference
dLp = L2-L1;

% chroma difference
dCp = C2p-C1p;

% unwrapped hue angle difference
dh = h2p-h1p;

% hue angle difference
dhp = dh;

ind = dh>pi;
dhp(ind) = dh(ind)-2*pi;

ind = dh<-pi;
dhp(ind) = dh(ind)+2*pi;

dhp(C1p.*C2p==0) = 0;

% hue difference
dHp = 2.*sqrt(C1p.*C2p).*sin(dhp./2);

% mean lightness
Lp = (L1+L2)./2;

% mean adjusted chroma
Cp = (C1p+C2p)./2;

% mean adjusted hue angle
hp = (h1p+h2p)./2;

ind = abs(dh)>pi & (h1p+h2p)<2*pi;
hp(ind) = (h1p(ind)+h2p(ind)+2*pi)./2;

ind = abs(dh)>pi & (h1p+h2p)>=2*pi;
hp(ind) = (h1p(ind)+h2p(ind)-2*pi)./2;

ind = C1p.*C2p==0;
hp(ind) = h1p(ind)+h2p(ind);

% hue weighting factor
T = 1 ...
    - 0.17.*cos(hp-pi/6) ...
    + 0.24.*cos(2.*hp) ...
    + 0.32.*cos(3.*hp+pi/30) ...
    - 0.20.*cos(4.*hp-7*pi/20);

% rotation angle
dtheta = (pi/6).*exp(-((hp-55*pi/36)./(5*pi/36)).^2);

% chroma rotation factor
Rc = 2.*sqrt(Cp.^7./(Cp.^7+25^7));

% lightness weighting function
Sl = 1+0.015.*(Lp-50).^2./sqrt(20+(Lp-50).^2);

% chroma weighting function
Sc = 1+0.045.*Cp;

% hue weighting function
Sh = 1+0.015.*Cp.*T;

% rotation term
Rt = -Rc.*sin(2.*dtheta);

% weighted colour differences
termL = dLp./(kL.*Sl);
termC = dCp./(kC.*Sc);
termH = dHp./(kH.*Sh);

% CIEDE2000 colour difference
dE = sqrt(termL.^2+termC.^2+termH.^2+Rt.*termC.*termH);

end