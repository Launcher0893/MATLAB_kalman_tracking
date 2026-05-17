function textOut = bilingualText(chineseText, englishText)
%BILINGUALTEXT 返回当前项目优先使用的显示文本。
%   课程提交版本默认优先显示中文；若中文为空，则退回英文文本。
%   该工具函数可用于在同一套代码中兼容中英文界面文案。

if nargin < 2 || strlength(string(englishText)) == 0
    textOut = chineseText;
    return;
end

if nargin < 1 || strlength(string(chineseText)) == 0
    textOut = englishText;
    return;
end

textOut = chineseText;
end
