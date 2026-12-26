function F = demo_payload(t)
% Force of the held object on the TCP (point mass, as SPEC section 6): F = m (g - a_TCP) while an object is held, else 0.
% a_TCP is the reference TCP acceleration (central second difference of the reference TCP position, h = 1e-4 s), so the
% force does not depend on this network's outputs (no algebraic loop). Applied by the External Force block (world frame).
global DEMO
m = DEMO.mObj*any(t >= DEMO.tAttach & t < DEMO.tDetach);
if m == 0, F = zeros(3,1); return; end
h = 1e-4; p = @(s) getfield(fk_6r(ref_6r(DEMO.TR, s), DEMO.P), 'TCP');
a = (p(t + h) - 2*p(t) + p(t - h))/h^2;
F = m*(DEMO.P.g(:) - a);
end
