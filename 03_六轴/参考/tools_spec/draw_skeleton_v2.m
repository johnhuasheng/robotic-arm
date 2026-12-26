function draw_skeleton_v2
% Reference figure for SPEC_3a v2 (values must match SPEC_3a.md). Writes ../skeleton_reference.png/.svg
here = fileparts(mfilename('fullpath')); outDir = fileparts(here);
P.d1=200; P.a1=60; P.a2=250; P.a3=40; P.d4=220; P.d6=70; P.tool=100; P.crank=60; P.gamma=165;
phi = atand(P.a3/P.d4);
C.arm=[0.91 0.36 0.07]; C.ax=[0.15 0.39 0.92]; C.ang=[0.09 0.6 0.25]; C.link=[0.85 0.7 0.0];
C.grey=[0.55 0.55 0.6]; C.w=[0.5 0.2 0.85]; C.mot=[0.35 0.4 0.48];
fn = 'Microsoft YaHei';
f = figure('Visible','off','Color','w','Units','pixels','Position',[0 0 1200 825]);
set(f,'DefaultTextFontName',fn,'DefaultAxesFontName',fn,'DefaultTextFontSize',6,'DefaultTextInterpreter','none');
annotation(f,'textbox',[0 0.95 1 0.04],'String', ...
    '六自由度桌面机械臂 v2 — 运动学骨架参考图（权威数值见 SPEC_3a.md；外形仅示意）', ...
    'EdgeColor','none','HorizontalAlignment','center','FontSize',11,'FontWeight','bold','FontName',fn,'Interpreter','none');

%% 1 side view, zero pose
a = axes(f,'Position',[0.03 0.50 0.60 0.43]); prep(a,[-170 760],[-45 345]);
ptitle(f,a,'① 侧视图（沿 −Z 看，Z 朝向读者）· 零位姿：全部关节角 = 0，手臂水平伸向 +X');
ground(a,-150,740);
rectangle(a,'Position',[-80 0 160 70],'FaceColor',[0.9 0.9 0.92],'EdgeColor',C.grey,'LineStyle','--');
rectangle(a,'Position',[-65 70 165 165],'Curvature',0.15,'FaceColor',[0.95 0.95 0.96],'EdgeColor',C.grey,'LineStyle','--');
text(a,-160,40,{'底座/转台','（外形示意）'},'Color',C.grey,'FontSize',6);
plot(a,[0 0],[-30 330],'-.','Color',C.ax,'LineWidth',1.5); arrow(a,[0 300],[0 330],C.ax,2);
text(a,8,335,'J1 轴 = +Y','Color',C.ax,'FontWeight','bold');
J2=[P.a1 P.d1]; J3=[P.a1+P.a2 P.d1]; J4f=[J3(1) P.d1+P.a3]; W=[J3(1)+P.d4 J4f(2)]; F=W+[P.d6 0]; T=F+[P.tool 0];
plot(a,[0 0 J2(1)],[0 P.d1 P.d1],'-','Color',C.arm,'LineWidth',4);
plot(a,[J2(1) J3(1)],[J2(2) J3(2)],'-','Color',C.arm,'LineWidth',5);
plot(a,[J3(1) J4f(1) W(1) F(1)],[J3(2) J4f(2) W(2) F(2)],'-','Color',C.arm,'LineWidth',5);
plot(a,[F(1) T(1)],[F(2) T(2)],'--','Color',C.grey,'LineWidth',1.5);
plot(a,[F(1) F(1)],F(2)+[-25 25],'-','Color',[0.15 0.15 0.2],'LineWidth',5);
jointZ(a,J2,C.ax); jointZ(a,J3,C.ax); jointZ(a,W,C.w);
plot(a,W(1)+12*cosd(0:5:360),W(2)+12*sind(0:5:360),':','Color',C.w,'LineWidth',1.5);
text(a,J2(1)-25,J2(2)+16,'J2','Color',C.ax,'FontWeight','bold'); text(a,J3(1)-8,J3(2)-20,'J3','Color',C.ax,'FontWeight','bold');
plot(a,[J3(1)-10 W(1)+10],[J4f(2) J4f(2)],'-.','Color',C.ax,'LineWidth',1);
arrow(a,[380 J4f(2)+14],[420 J4f(2)+14],C.ax,1.5); text(a,372,J4f(2)+28,'J4 轴 = 沿小臂 +X','Color',C.ax,'FontWeight','bold');
text(a,W(1)-40,W(2)-28,{'W 腕心 (J5)','J4、J5、J6 交于此点'},'Color',C.w,'FontSize',6);
arrow(a,[F(1)+5 F(2)],[F(1)+60 F(2)],C.ax,2); text(a,F(1)+8,F(2)+20,'J6 = 工具轴 +X','Color',C.ax,'FontWeight','bold');
text(a,F(1)+6,F(2)-40,'F 法兰','FontSize',6); text(a,T(1)-30,T(2)-18,'TCP（暂定）','Color',C.grey,'FontSize',6);
yd = 300;
dimH(a,0,J2(1),yd,'a1 = 60'); dimH(a,J2(1),J3(1),yd,'a2 = 250（肩 → 肘）');
dimH(a,J3(1),W(1),yd,'d4 = 220（→ 腕心）'); dimH(a,W(1),F(1),yd,'d6 = 70'); dimH(a,F(1),T(1),yd,'tool = 100');
for x=[0 J2(1) J3(1) W(1) F(1) T(1)], plot(a,[x x],[min(yd,330)-4 245],':','Color',C.grey); end
dimV(a,-100,0,P.d1,'d1 = 200'); dimV(a,J3(1)+28,J3(2),J4f(2),'a3 = 40');
text(a,250,120,{'零位点 (mm)：J2 (60, 200, 0)   J3 (310, 200, 0)','W (530, 240, 0)   F (600, 240, 0)   TCP (700, 240, 0)', ...
    '肘部偏置使 J4 轴高于 J3 轴 40 mm；肩部 J2 相对 J1 轴前偏 60 mm'},'FontSize',6.5);
frame(a,[120 25],45,'X','Y','Z（朝向读者）',C);

%% 2 angle definitions + parallelogram, example q2=60 q3=-90
a = axes(f,'Position',[0.66 0.50 0.32 0.43]); prep(a,[-130 520],[-60 420]);
ptitle(f,a,'② 角度定义与 J3 平行四边形（示例 q2 = +60°，q3 = −90°）');
q2=60; q3=-90; o=[0 0]; e=@(t)[cosd(t) sind(t)];
J3=o+P.a2*e(q2); fd=q2+q3; Jf=J3+P.a3*e(fd+90); Wp=Jf+P.d4*e(fd);
plot(a,[0 0],[-50 0],'-','Color',C.arm,'LineWidth',4); plot(a,[-120 500],[-50 -50],'k-','LineWidth',1.5);
plot(a,[o(1) J3(1)],[o(2) J3(2)],'-','Color',C.arm,'LineWidth',5);
plot(a,[J3(1) Jf(1) Wp(1)],[J3(2) Jf(2) Wp(2)],'-','Color',C.arm,'LineWidth',5);
ext=J3+150*e(q2); plot(a,[J3(1) ext(1)],[J3(2) ext(2)],'--','Color',C.grey);
plot(a,[0 170],[0 0],'--','Color',C.grey);
Jfx=Jf-60*e(fd); plot(a,[Jfx(1) Wp(1)+30*cosd(fd)],[Jfx(2) Wp(2)+30*sind(fd)],'-.','Color',C.ax);
arc(a,o,95,0,q2,C.ang); text(a,100,40,{'q2：大臂相对 +X','逆时针为正'},'Color',C.ang,'FontSize',6);
arc(a,J3,110,q2,q2+q3,C.ang); text(a,J3(1)+70,J3(2)+95,{'q3 = −90°：J4 轴相对大臂延长线','逆时针为正（此处顺时针，取负）'},'Color',C.ang,'FontSize',6);
text(a,Jf(1)+10,Jf(2)+22,'a3','Color',C.ax,'FontSize',6);
cr=(fd+P.gamma); A=o+P.crank*e(cr); B=J3+P.crank*e(cr);
plot(a,[o(1) A(1) B(1) J3(1)],[o(2) A(2) B(2) J3(2)],'-','Color',C.link,'LineWidth',3);
plot(a,[A(1) B(1)],[A(2) B(2)],'o','MarkerFaceColor',C.link,'MarkerEdgeColor','k','MarkerSize',7);
arc(a,o,40,q2,cr,C.link); text(a,-135,165,{'ψ = q3 + 165°','（曲柄与大臂夹角，','须在 15°–165°）'},'Color',[0.6 0.5 0],'FontSize',6);
text(a,-135,235,{'连杆 = a2 = 250','曲柄 = 摇杆 = 60'},'Color',[0.6 0.5 0],'FontSize',6);
jointZ(a,o,C.ax); jointZ(a,J3,C.ax); jointZ(a,Wp,C.w); text(a,Wp(1)+10,Wp(2)-18,'W','Color',C.w,'FontWeight','bold');
text(a,60,-30,{sprintf('肘部奇异：q3 = −φ = −%.2f°（J2、J3、W 共线）',phi),'首选 q3 < −φ（肘上）'},'FontSize',6);

%% 3 top view
a = axes(f,'Position',[0.03 0.05 0.34 0.38]); prep(a,[-150 560],[-330 170]);
ptitle(f,a,'③ 俯视图（从 +Y 向下看）· J1 回转');
th=0:3:360; patch(a,90*cosd(th),90*sind(th),[0.9 0.9 0.92],'EdgeColor',C.grey);
% screen x = world X, screen y = -world Z
plot(a,[0 500],[0 0],'-','Color',C.arm,'LineWidth',4); jointY(a,[0 0],C.ax);
plot(a,[0 500*cosd(30)],[0 500*sind(30)],'--','Color',[0.95 0.55 0.3],'LineWidth',2.5);
plot(a,[P.a1 P.a1],[-25 25],'-','Color',C.ax,'LineWidth',2); text(a,P.a1+5,-40,'J2 轴（∥Z），距 J1 轴 a1 = 60','Color',C.ax,'FontSize',6);
arc(a,[0 0],230,0,30,C.ang); text(a,240,75,{'q1 > 0：俯视逆时针','（绕 +Y 右手定则，+X 转向 −Z）'},'Color',C.ang,'FontSize',6);
text(a,-140,-120,'J1 轴 +Y 朝向读者','Color',C.ax,'FontSize',6);
text(a,100,-190,{'所有运动学轴线零位时都在 Z = 0 平面内，','无侧向偏置；大臂可做 U 形叉或单侧板，','平行四边形连杆在侧面，但轴线不偏移。'},'FontSize',6);
arrow(a,[-120 -250],[-60 -250],[0.85 0.1 0.1],2); text(a,-55,-250,'X','Color',[0.85 0.1 0.1],'FontWeight','bold');
arrow(a,[-120 -250],[-120 -310],C.ax,2); text(a,-112,-315,'Z','Color',C.ax,'FontWeight','bold');

%% 4 drive layout
a = axes(f,'Position',[0.40 0.05 0.58 0.38]); prep(a,[-170 760],[-45 345]);
ptitle(f,a,'④ 电机与关键传动布局（零位侧视示意；“内部建模”= 做出内部结构并用剖视展示）');
ground(a,-150,740);
J2=[P.a1 P.d1]; J3=[P.a1+P.a2 P.d1]; J4f=[J3(1) P.d1+P.a3]; W=[J3(1)+P.d4 J4f(2)]; F=W+[P.d6 0];
plot(a,[0 0 J2(1) J3(1) J4f(1) W(1) F(1)],[0 P.d1 P.d1 J3(2) J4f(2) W(2) F(2)],'-','Color',[0.98 0.78 0.65],'LineWidth',4);
rectangle(a,'Position',[-80 0 160 70],'EdgeColor',C.grey,'LineStyle','--');
plot(a,[-70 70],[72 72],'-','Color',[0.2 0.6 0.3],'LineWidth',4); text(a,90,62,'J1 内齿圈 + 交叉滚子回转支承','Color',[0.2 0.5 0.3],'FontSize',6);
rectangle(a,'Position',[-62 80 34 110],'Curvature',0.2,'FaceColor',C.mot,'EdgeColor','k');
text(a,-165,170,{'M1 立式外露','电机 + 小齿轮'},'FontSize',6);
mot(a,J2,22,C); text(a,J2(1)-20,J2(2)-45,{'M2 / M3 与 J2 同轴','（转台两侧）'},'FontSize',6);
cr=P.gamma; A=J2+P.crank*[cosd(cr) sind(cr)]; B=J3+P.crank*[cosd(cr) sind(cr)];
plot(a,[J2(1) A(1) B(1) J3(1)],[J2(2) A(2) B(2) J3(2)],'-','Color',C.link,'LineWidth',3);
text(a,95,252,{'M3 → 平行四边形','→ J3（内部建模）'},'Color',[0.6 0.5 0],'FontSize',6);
rectangle(a,'Position',[J3(1)-85 J4f(2)-17 70 34],'Curvature',0.3,'FaceColor',C.mot,'EdgeColor','k');
text(a,J3(1)-110,J4f(2)+45,'M4 肘后，与 J4 同轴（兼配重）','FontSize',6);
p1=[J3(1)+55 J4f(2)]; r1=14; r2=24;
mot(a,p1,r1,C); pulley(a,W,r2,[0.2 0.5 0.3]);
plot(a,[p1(1) W(1)],[p1(2)+r1 W(2)+r2],'-','Color',[0.2 0.5 0.3],'LineWidth',2);
plot(a,[p1(1) W(1)],[p1(2)-r1 W(2)-r2],'-','Color',[0.2 0.5 0.3],'LineWidth',2);
text(a,p1(1)-20,p1(2)-55,{'M5 装在小臂上（轴 ∥ J5，随 J4 转）','→ 同步带 → J5（内部建模）'},'Color',[0.2 0.5 0.3],'FontSize',6);
rectangle(a,'Position',[W(1)+26 W(2)-13 38 26],'Curvature',0.3,'FaceColor',C.mot,'EdgeColor','k');
plot(a,[F(1) F(1)],F(2)+[-25 25],'-','Color',[0.15 0.15 0.2],'LineWidth',5);
text(a,W(1)-10,W(2)+60,{'M6 腕头内，与 J6 同轴','（须放进 d6 = 70）'},'FontSize',6);
text(a,330,110,{'外露风格：M1、M3、M5 做成带散热筋的圆柱电机；连杆用对比色。','M2、M4、M6：电机 + 减速器圆柱黑箱。','不出现任何文字、Logo。'},'FontSize',6);

exportgraphics(f,fullfile(outDir,'skeleton_reference.png'),'Resolution',200);
set(f,'Renderer','painters'); print(f,fullfile(outDir,'skeleton_reference.svg'),'-dsvg');
fprintf('WROTE png; figure pixel size requested 1200x825, actual %s\n',mat2str(get(f,'Position')));
close(f);
end

function prep(a,xl,yl), hold(a,'on'); xlim(a,xl); ylim(a,yl); daspect(a,[1 1 1]); axis(a,'off'); end
function ground(a,x0,x1)
plot(a,[x0 x1],[0 0],'k-','LineWidth',2);
for x=x0:25:x1, plot(a,[x x-12],[0 -12],'-','Color',[0.4 0.4 0.4]); end
text(a,x1-80,-30,'桌面 Y = 0','Color',[0.4 0.4 0.4],'FontSize',6);
end
function jointZ(a,p,c)
t=0:5:360; patch(a,p(1)+11*cosd(t),p(2)+11*sind(t),'w','EdgeColor',c,'LineWidth',2.5);
plot(a,p(1),p(2),'.','Color',c,'MarkerSize',14);
end
function jointY(a,p,c), jointZ(a,p,c); end
function mot(a,p,r,C), t=0:5:360; patch(a,p(1)+r*cosd(t),p(2)+r*sind(t),C.mot,'EdgeColor','k'); plot(a,p(1),p(2),'w.','MarkerSize',10); end
function pulley(a,p,r,c), t=0:5:360; plot(a,p(1)+r*cosd(t),p(2)+r*sind(t),'-','Color',c,'LineWidth',2); end
function arrow(a,p0,p1,c,w)
plot(a,[p0(1) p1(1)],[p0(2) p1(2)],'-','Color',c,'LineWidth',w);
d=p1-p0; d=d/norm(d); n=[-d(2) d(1)]; h=9;
patch(a,[p1(1) p1(1)-h*d(1)+0.5*h*n(1) p1(1)-h*d(1)-0.5*h*n(1)],[p1(2) p1(2)-h*d(2)+0.5*h*n(2) p1(2)-h*d(2)-0.5*h*n(2)],c,'EdgeColor',c);
end
function arc(a,o,r,t0,t1,c)
t=linspace(t0,t1,40); plot(a,o(1)+r*cosd(t),o(2)+r*sind(t),'-','Color',c,'LineWidth',2);
d=[cosd(t1) sind(t1)]; tg=sign(t1-t0)*[-d(2) d(1)]; arrow(a,o+r*d-6*tg,o+r*d,c,2);
end
function dimH(a,x0,x1,y,s)
plot(a,[x0 x1],[y y],'-','Color',[0.25 0.25 0.3]);
plot(a,[x0 x0],y+[-5 5],'-','Color',[0.25 0.25 0.3]); plot(a,[x1 x1],y+[-5 5],'-','Color',[0.25 0.25 0.3]);
text(a,(x0+x1)/2,y+12,s,'HorizontalAlignment','center','FontSize',6);
end
function dimV(a,x,y0,y1,s)
plot(a,[x x],[y0 y1],'-','Color',[0.25 0.25 0.3]);
plot(a,x+[-5 5],[y0 y0],'-','Color',[0.25 0.25 0.3]); plot(a,x+[-5 5],[y1 y1],'-','Color',[0.25 0.25 0.3]);
text(a,x+6,(y0+y1)/2,s,'FontSize',6);
end
function frame(a,o,L,sx,sy,sz,C)
arrow(a,o,o+[L 0],[0.85 0.1 0.1],2); text(a,o(1)+L+4,o(2),sx,'Color',[0.85 0.1 0.1],'FontWeight','bold');
arrow(a,o,o+[0 L],C.ang,2); text(a,o(1)-4,o(2)+L+10,sy,'Color',C.ang,'FontWeight','bold');
jointZ(a,o,C.ax); text(a,o(1)+6,o(2)-16,sz,'Color',C.ax,'FontSize',5.5);
end

function ptitle(f,a,s)
p=a.Position; annotation(f,'textbox',[p(1) p(2)+p(4) p(3) 0.03],'String',s,'EdgeColor','none','FontSize',8,'FontName','Microsoft YaHei','Interpreter','none','VerticalAlignment','bottom');
end
