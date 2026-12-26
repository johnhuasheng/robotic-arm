function y = demo_grip(t)
% Gripper finger motion of the demo (parallelogram linkage of the CAD gripper, see Robot6.cs 'grip_*' parts).
% delta(t) = link rotation away from the closed CAD pose (0 = closed: 18 mm between the pads), smooth quintic
% transitions from demo_task (DEMO.grip rows: start time, from, to; each lasts DEMO.tClose).
% Each finger translates with its finger pin, which turns about the palm pin at radius L = |(30, 10)| mm:
%   d = L [cos(phi0 + delta) - cos(phi0), s (sin(phi0 + delta) - sin(phi0))],  phi0 = atan(10/30), side s = +-1.
% y = [link angle +side; link angle -side; finger dx; finger dy +side; finger dy -side] (rad, m).
global DEMO
G = DEMO.grip; d = G(1,2);
for k = 1:size(G,1)
    if t >= G(k,1)
        s = min(1, (t - G(k,1))/DEMO.tClose); d = G(k,2) + (G(k,3) - G(k,2))*(10*s^3 - 15*s^4 + 6*s^5);
    end
end
L = hypot(0.030, 0.010); p0 = atan2(0.010, 0.030);
dx = L*(cos(p0 + d) - cos(p0)); dy = L*(sin(p0 + d) - sin(p0));
y = [d; -d; dx; dy; -dy];
end
