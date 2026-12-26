function [ok, rule] = selfcol_limit_6r(q, P)
% SPEC 5b (v2.3) wrist soft limit S3 against elbow self-collision (CAD body scan, cad\bodyscan_*.csv).
%   S3a: q3 < P.s3a.q3  ->  q4 outside the open band (P.s3a.q4(1), P.s3a.q4(2))   (M5 motor vs upper arm)
%   S3b: q3 < P.s3b.q3  ->  |q5| <= P.s3b.q5max                                   (gripper vs upper arm)
% q is n x 6 in rad; ok(k) true when both hold; rule(k) = 0 ok, 1 S3a violated, 2 S3b, 3 both.
q3 = q(:,3); q4 = atan2(sin(q(:,4)), cos(q(:,4))); q5 = q(:,5); tol = 1e-9;
badA = q3 < P.s3a.q3 - tol & q4 > P.s3a.q4(1) + tol & q4 < P.s3a.q4(2) - tol;
badB = q3 < P.s3b.q3 - tol & abs(q5) > P.s3b.q5max + tol;
rule = badA + 2*badB; ok = rule == 0;
end
