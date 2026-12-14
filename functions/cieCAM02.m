
% CIE CAM02 forward
%
% Author: Frederic Rudawski
% Date: 04.03.2022 - last edited 13.12.2026


function [cam02,parameter] = cieCAM02(XYZ,wp,cond,La,Yb)

% check input
if nargin < 1
    error('cieCAM02:Input','XYZ coordinates are required.');
end
if ~isnumeric(XYZ) || ~isreal(XYZ) || isempty(XYZ) || ...
        ndims(XYZ) ~= 2 || size(XYZ,2) ~= 3 || ...
        any(~isfinite(XYZ(:)))
    error('cieCAM02:Input','XYZ must be a real finite N-by-3 matrix.');
end
if ~exist('cond','var')
    cond = 'ave';
end
if ~exist('wp','var')
    wp = ciewhitepoint('E').*100;
end
if ischar(wp)
    wp = ciewhitepoint(wp).*100;
end
if ~isnumeric(wp) || ~isreal(wp) || ...
        numel(wp) ~= 3 || any(~isfinite(wp(:))) || ...
        any(wp(:) <= 0)
    error('cieCAM02:Input','Invalid whitepoint.');
end

XYZ = double(XYZ);
wp = double(reshape(wp,1,3));

if ~exist('La','var')
    La = XYZ(1,2)./5;
end
if ~exist('Yb','var')
    Yb = wp(2)./5;
end
if ~isnumeric(La) || ~isreal(La) || ~isscalar(La) || ...
        ~isfinite(La) || La <= 0
    error('cieCAM02:Input','La must be a positive finite scalar.');
end
if ~isnumeric(Yb) || ~isreal(Yb) || ~isscalar(Yb) || ...
        ~isfinite(Yb) || Yb <= 0
    error('cieCAM02:Input','Yb must be a positive finite scalar.');
end

% viewing condition surround
switch cond
    case 'ave' % average
        c = 0.69;
        Nc = 1;
        F = 1;
    case 'dim'
        c = 0.59;
        Nc = 0.9;
        F = 0.9;
    case 'dark'
        c = 0.525;
        Nc = 0.8;
        F = 0.8;
    otherwise
        error('cieCAM02:Input','Invalid surround condition.');
end

% CIE CAT02 transformation matrix
Mcat = [0.7328 0.4296 -0.1624;-0.7036 1.6975 0.0061;0.003 0.0136 0.9834];

% CIE CAT02 inverse matrix
Mcatinv = [1.096124 -0.278869 0.182745;0.454369 0.473533 0.072098;-0.009628 -0.005698 1.015326];

% Hunt-Pointer-Estevez space transformation matrix
Mhpe = [0.38971 0.68898 -0.07868;-0.22981 1.1834 0.04641;0 0 1];

% transform XYZ to RGB
RGB = Mcat*XYZ';

% factor D
D = F.*(1-(1./3.6).*exp(-(La+42)./92));
D = min(max(D,0),1);

% Whitepoint RGB
RGBw = Mcat*wp';

if any(RGBw == 0)
    error('cieCAM02:Input','Invalid CAT02 whitepoint response.');
end

Rc = (wp(2).*D./RGBw(1)+(1-D)).*RGB(1,:);
Gc = (wp(2).*D./RGBw(2)+(1-D)).*RGB(2,:);
Bc = (wp(2).*D./RGBw(3)+(1-D)).*RGB(3,:);

Rw = (wp(2).*D./RGBw(1)+(1-D)).*RGBw(1,:);
Gw = (wp(2).*D./RGBw(2)+(1-D)).*RGBw(2,:);
Bw = (wp(2).*D./RGBw(3)+(1-D)).*RGBw(3,:);

% constants
k = 1./(5.*La+1);
FL = 0.2.*k.^4.*(5.*La)+0.1.*(1-k.^4).^2.*(5.*La).^(1/3);
n = Yb./wp(2);
Nbb = 0.725.*(1./n).^(0.2);
z = 1.48+sqrt(n);

% convert test source to Hunt-Pointer-Estevez space
RGB_ = Mhpe*Mcatinv*[Rc' Gc' Bc']';

% apply post-adaption non-linear compression to test source
RGBp = (FL.*abs(RGB_)./100).^0.42;
RGBa = sign(RGB_).*400.*RGBp./(27.13+RGBp)+0.1;

Ra = RGBa(1,:);
Ga = RGBa(2,:);
Ba = RGBa(3,:);

% convert whitepoint to Hunt-Pointer-Estevez space
RGBw_ = Mhpe*Mcatinv*[Rw Gw Bw]';

% apply post-adaption non-linear compression to whitepoint
RGBwp = (FL.*abs(RGBw_)./100).^0.42;
RGBwa = sign(RGBw_).*400.*RGBwp./(27.13+RGBwp)+0.1;

Rw = RGBwa(1,:);
Gw = RGBwa(2,:);
Bw = RGBwa(3,:);

% temporary cartesian representation
a = Ra-12.*Ga./11+Ba./11;
b = (1./9).*(Ra+Ga-2.*Ba);
h = mod(atan2d(b,a),360);

% black stimulus
indBlack = all(XYZ == 0,2)';
a(indBlack) = 0;
b(indBlack) = 0;
h(indBlack) = 0;

% compute et
et = 1./4.*(cos(h.*pi./180+2)+3.8);

% find index i
hq = h;
hq(hq<20.14) = hq(hq<20.14)+360;

hi = [20.14 90 164.25 237.53 380.14];
ei = [0.8 0.7 1 1.2 0.8];
Hi = [0 100 200 300 400];
H = zeros(size(h));

for ind = 1:length(hq)
    i = find(hi>hq(ind),1,'first')-1;
    if isempty(i)
        i = 4;
    end
    % Hue quadrature H
    H(ind) = Hi(i)+(100.*(hq(ind)-hi(i))./ei(i))./...
        ((hq(ind)-hi(i))./ei(i) + ...
        (hi(i+1)-hq(ind))./ei(i+1));
end

% achromatic response A
A = (2.*Ra+Ga+(1/20).*Ba-0.305).*Nbb;
Aw = (2.*Rw+Gw+(1/20).*Bw-0.305).*Nbb;

A(indBlack) = 0;

if ~isfinite(Aw) || Aw <= 0
    error('cieCAM02:Input','Invalid achromatic whitepoint response.');
end

% Lightness J
J = 100.*(A./Aw).^(c.*z);

% Brightness Q
Q = (4./c).*sqrt(J./100).*(Aw+4).*FL.^0.25;

% Temporary magnitude quantity t
t = ((5e4./13).*Nc.*Nbb.*et.*sqrt(a.^2+b.^2))./...
    (Ra+Ga+21./20.*Ba);

% Chroma C
C = t.^0.9.*sqrt(J./100).*(1.64-0.29.^n).^0.73;

% Colourfulness M
M = C.*FL.^0.25;

% Saturation s
S = 100.*sqrt(M./Q);

% black stimulus
J(indBlack) = 0;
Q(indBlack) = 0;
C(indBlack) = 0;
M(indBlack) = 0;
S(indBlack) = 0;
H(indBlack) = 0;

% cartesian coordinates
ac = C.*cosd(h);
bc = C.*sind(h);
am = M.*cosd(h);
bm = M.*sind(h);
as = S.*cosd(h);
bs = S.*sind(h);

% return structs
cam02.J = J;
cam02.C = C;
cam02.H = H;
cam02.M = M;
cam02.Q = Q;
cam02.s = S;
cam02.ac = ac;
cam02.bc = bc;
cam02.am = am;
cam02.bm = bm;
cam02.as = as;
cam02.bs = bs;
cam02.h = h;

parameter.wp = wp;
parameter.cond = cond;
parameter.c = c;
parameter.Nc = Nc;
parameter.F = F;
parameter.La = La;
parameter.Yb = Yb;
parameter.k = k;
parameter.FL = FL;
parameter.n = n;
parameter.Nbb = Nbb;
parameter.z = z;
parameter.Aw = Aw;
parameter.D = D;

end
