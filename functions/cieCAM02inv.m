
% CIE CAM02 inverse
%
% Author: Frederic Rudawski
% Date: 22.03.2022

function xyz = cieCAM02inv(cam02,XYZ,wp,cond,La,Yb)

% check input
if nargin == 2
    p = XYZ;
elseif nargin == 3
    [~,p] = cieCAM02(XYZ,wp);
elseif nargin == 4
    [~,p] = cieCAM02(XYZ,wp,cond);
elseif nargin == 5
    [~,p] = cieCAM02(XYZ,wp,cond,La);
elseif nargin == 6
    [~,p] = cieCAM02(XYZ,wp,cond,La,Yb);
else
    error('Wrong number of input parameters.')
end

if ~isstruct(cam02) || ...
        ~all(isfield(cam02,{'J','s','H'}))
    error('cieCAM02inv:Input','J, s and H are required.');
end

if ~isstruct(p) || ...
        ~all(isfield(p,{'c','Aw','FL','n','z','Nc','Nbb','wp','D'}))
    error('cieCAM02inv:Input','Invalid viewing condition parameters.');
end

J = cam02.J(:)';
S = cam02.s(:)';
H = cam02.H(:)';

if isempty(J) || numel(J) ~= numel(S) || numel(J) ~= numel(H)
    error('cieCAM02inv:Input','J, s and H must have equal lengths.');
end

if ~isreal(J) || ~isreal(S) || ~isreal(H) || ...
        any(~isfinite(J)) || any(~isfinite(S)) || ...
        any(~isfinite(H)) || any(J < 0) || ...
        any(S < 0) || any(H < 0 | H > 400)
    error('cieCAM02inv:Input','Invalid appearance correlates.');
end

if ~isscalar(p.FL) || ~isreal(p.FL) || ...
        ~isfinite(p.FL) || p.FL <= 0
    error('cieCAM02inv:Input','Invalid luminance adaptation factor.');
end

% starting with s
Q = 4./p.c.*sqrt(J./100).*(p.Aw+4).*p.FL.^(0.25);
C = (S./100).^2.*(Q./p.FL.^(0.25));

% h table 3
hi = [20.14 90 164.25 237.53 380.14];
ei = [0.8 0.7 1 1.2 0.8];
Hi = [0 100 200 300 400];
h = NaN(size(H));

% loop over H
for ind = 1:length(H)
    i = find(Hi>H(ind));
    if isempty(i)
        i = 5;
    end
    i = i(1)-1;
    % h'
    h(ind) = ((H(ind)-Hi(i)).* ...
        (ei(i+1).*hi(i)-ei(i).*hi(i+1))- ...
        100.*hi(i).*ei(i+1))./ ...
        ((H(ind)-Hi(i)).*(ei(i+1)-ei(i))- ...
        100.*ei(i+1));
end

h = mod(h,360);

% t
t = zeros(size(J));
ind = J > 0;
t(ind) = (C(ind)./(sqrt(J(ind)./100).* ...
    (1.64-0.29.^(p.n)).^(0.73))).^(1./0.9);

% compute et
et = 1./4.*(cos(h.*pi./180+2)+3.8);

% A
A = p.Aw.*(J./100).^(1./(p.c.*p.z));

% p1 - p3
p1 = Inf(size(t));
ind = t > 0;
p1(ind) = ((50000./13).*p.Nc.*p.Nbb.*et(ind))./t(ind);
p2 = (A./p.Nbb)+0.305;
p3 = 21/20;

% a and b
hr = h.*pi./180;
a = zeros(size(hr));
b = zeros(size(hr));

for ind = 1:length(hr)

    if t(ind) == 0
        continue;
    end

    if abs(sin(hr(ind))) >= abs(cos(hr(ind)))

        p4 = p1(ind)./sin(hr(ind));

        b(ind) = (p2(ind).*(2+p3).*(460/1403))./ ...
            (p4+(2+p3).*(220./1403).* ...
            (cos(hr(ind))./sin(hr(ind)))- ...
            (27/1403)+p3.*(6300./1403));

        a(ind) = b(ind).*cos(hr(ind))./sin(hr(ind));

    else

        p5 = p1(ind)./cos(hr(ind));

        a(ind) = (p2(ind).*(2+p3).*(460/1403))./ ...
            (p5+(2+p3).*(220./1403)- ...
            ((27./1403)-p3.*(6300./1403)).* ...
            (sin(hr(ind))./cos(hr(ind))));

        b(ind) = a(ind).*sin(hr(ind))./cos(hr(ind));

    end

end

% RGBa
Ra = 460./1403.*p2 + 451./1403.*a + 288./1403.*b;
Ga = 460./1403.*p2 - 891./1403.*a - 261./1403.*b;
Ba = 460./1403.*p2 - 220./1403.*a - 6300./1403.*b;

% RGB_
RGBa = [Ra; Ga; Ba]-0.1;

if any(abs(RGBa(:)) >= 400)
    error('cieCAM02inv:Input','Invalid compressed RGB response.');
end

RGB_ = sign(RGBa).*100./p.FL.* ...
    ((27.13.*abs(RGBa))./(400-abs(RGBa))).^(1./0.42);

R_ = RGB_(1,:);
G_ = RGB_(2,:);
B_ = RGB_(3,:);

% M_HPE inverse
M_HPE_inv = [1.910197 -1.112124  0.201908;0.370950  0.629054 -0.000008;0.000000  0.000000  1.000000];

% CIE CAT02 transformation matrix
Mcat = [0.7328 0.4296 -0.1624;-0.7036 1.6975 0.0061;0.003 0.0136 0.9834];

% RGBc
RGBc = Mcat * M_HPE_inv * ([R_' G_' B_'])';

% CIE CAT02 inverse matrix
Mcatinv = [1.096124 -0.278869 0.182745;0.454369 0.473533 0.072098;-0.009628 -0.005698 1.015326];

% RGBw
RGBw = Mcat*p.wp(:);

R = RGBc(1,:)./(p.wp(2).*p.D./RGBw(1)+1-p.D);
G = RGBc(2,:)./(p.wp(2).*p.D./RGBw(2)+1-p.D);
B = RGBc(3,:)./(p.wp(2).*p.D./RGBw(3)+1-p.D);

xyz = (Mcatinv * [R' G' B']')';

% black stimulus
xyz(J == 0,:) = 0;

end
