function convert_explorer_shot()
% Converts the real Mechanics Explorer screenshot (JPEG frame from the screenshot tool) to PNG without
% changing pixel content, and checks the result with imfinfo. The source JPEG is kept as evidence.
root = fileparts(mfilename('fullpath'));
src = fullfile(root, 'mechanics_explorer_Yup_source.jpg');
dst = fullfile(root, 'mechanics_explorer_Yup.png');
A = imread(src);
imwrite(A, dst);
B = imread(dst);
s = imfinfo(src); d = imfinfo(dst);
assert(strcmp(d.Format, 'png'), 'output is not PNG');
assert(isequal(size(A), size(B)) && isequal(A, B), 'PNG pixels differ from the decoded source');
fprintf('SOURCE %s %dx%d %s\n', s.Format, s.Width, s.Height, src);
fprintf('PNG    %s %dx%d bitdepth %d colortype %s %s\n', d.Format, d.Width, d.Height, d.BitDepth, d.ColorType, dst);
fprintf('CONVERT_OK pixels identical to decoded JPEG\n');
end
