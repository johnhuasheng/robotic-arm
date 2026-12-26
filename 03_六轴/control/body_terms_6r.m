function y = body_terms_6r(q, qd, v, a, P, P0, Bs)
% M(q) a + C(q, qd) v + G(q) for one body set, with the Christoffel-symbol C:
% C(q, x) y = (h(x + y) - h(x) - h(y)) / 2, h(x) = RNE(q, x, 0) with gravity removed (P0.g = 0).
% For v = qd this equals plain RNE(q, qd, a).
z = zeros(1,6);
y = rne_6r(q, z, a, P, Bs) + 0.5*(rne_6r(q, qd + v, z, P0, Bs) - rne_6r(q, qd, z, P0, Bs) - rne_6r(q, v, z, P0, Bs));
end
