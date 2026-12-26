function y = demo_object(t)
% Poses of the three demo objects (visual): each rests on its pick stand until it is gripped, is carried at the
% reference TCP pose while held, and rests on the stack after its release. The reference is used (not the measured
% joints) so that the object inputs do not depend on this network's outputs (no algebraic loop); the measured TCP
% differs from it by about 0.1 mm at most (demo_pickplace reports it).
% y = 6 values per object, [x y z (m); a b c (rad)] for the chain Cartesian -> Ry(a) -> Rx(b) -> Rz(c) -> Rg in
% arm6_demo, so that the object frame equals the tool frame: Ry(a) Rx(b) Rz(c) = R_tool * Rg'.
global DEMO
y = zeros(18,1);
for i = 1:3
    if t < DEMO.tAttach(i), q = DEMO.qPick(i,:); elseif t < DEMO.tDetach(i), q = ref_6r(DEMO.TR, t); else, q = DEMO.qPlace(i,:); end
    K = fk_6r(q, DEMO.P); R = K.Rtool*DEMO.Rg.';
    b = asin(max(-1, min(1, -R(2,3)))); a = atan2(R(1,3), R(3,3)); c = atan2(R(2,1), R(2,2));
    y(6*i-5:6*i) = [K.TCP(:); a; b; c];
end
end
