function K = fk_6r(q, P)
% Forward kinematics per SPEC_3a v2 section 4 (SI). q: 6 joint angles [rad].
% Body i frame is world-aligned at q = 0; its origin K.p(:,i) lies on joint i axis K.z(:,i).
q = q(:).';
R1 = ry(q(1));
R2 = R1*rz(q(2));                 % upper arm
R3 = R1*rz(q(2)+q(3));            % elbow housing / forearm frame, x along J4
R4 = R3*rx(q(4));
R5 = R4*rz(q(5));
R6 = R5*rx(q(6));                 % tool frame
J2 = R1*[P.a1; P.d1; 0];
J3 = J2 + R2*[P.a2; 0; 0];
J4 = J3 + R3*[0; P.a3; 0];        % foot of the J3-J4 common perpendicular on J4
W  = J4 + R3*[P.d4; 0; 0];
K.p = [zeros(3,1) J2 J3 J4 W W];
K.R = cat(3, R1, R2, R3, R4, R5, R6);
K.z = [[0;1;0] R1(:,3) R2(:,3) R3(:,1) R4(:,3) R5(:,1)];
K.J2 = J2; K.J3 = J3; K.J4 = J4; K.W = W;
K.F = W + P.d6*R6(:,1);
K.TCP = W + (P.d6 + P.tool)*R6(:,1);
K.Rtool = R6;
end

function R = rx(a), R = [1 0 0; 0 cos(a) -sin(a); 0 sin(a) cos(a)]; end
function R = ry(a), R = [cos(a) 0 sin(a); 0 1 0; -sin(a) 0 cos(a)]; end
function R = rz(a), R = [cos(a) -sin(a) 0; sin(a) cos(a) 0; 0 0 1]; end
