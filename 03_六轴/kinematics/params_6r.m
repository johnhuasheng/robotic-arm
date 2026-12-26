function P = params_6r()
% SPEC_3a v2 parameters (03_六轴\参考\SPEC_3a.md, sections 3/5/9), SI units.
P.d1 = 0.200;  P.a1 = 0.060;  P.a2 = 0.250;  P.a3 = 0.040;
P.d4 = 0.220;  P.d6 = 0.070;  P.tool = 0.100;
P.L3  = hypot(P.d4, P.a3);           % J3 -> W distance
P.phi = atan2(P.a3, P.d4);           % elbow singularity at q3 = -phi
P.qmin = deg2rad([-170 -45 -150 -180 -120 -180]);
P.qmax = deg2rad([ 170 150    0  180  120  180]);
P.gamma  = deg2rad(165);             % v2 J3 parallelogram (removed in SPEC v3.0; kept for the v2 tools): crank = forearm direction + gamma
P.psiWin = deg2rad([15 165]);        % allowed crank/upper-arm angle psi = q3 + gamma
P.crank  = 0.060;
P.ySoft  = 0.080;                    % SPEC 5b (v2.2) soft limit: W and TCP at Y >= 80 mm above the table
P.s3a = struct('q3', deg2rad(-105), 'q4', deg2rad([45 135]));   % SPEC 5b (v2.3) S3a: q3 < -105 -> q4 not in (45, 135) deg
P.s3b = struct('q3', deg2rad(-130), 'q5max', deg2rad(65));     % SPEC 5b (v2.3) S3b: q3 < -130 -> |q5| <= 65 deg
P.g = [0; -9.81; 0];
end
