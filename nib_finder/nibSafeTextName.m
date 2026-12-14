function safeName = nibSafeTextName(textName, maxLength)
%NIBSAFETEXTNAME A file-name-safe, length-limited version of a text name.
%   safeName = nibSafeTextName(textName, maxLength)
%
%   Non-alphanumeric runs become one underscore, leading and trailing
%   underscores go. A name longer than maxLength (default 40) is cut and
%   given a 6-character hash of the FULL cleaned name, so that texts whose
%   names share a long prefix (every Berlin papyrus, say) still get
%   different files: <first maxLength-7 characters>_<hash>.

if nargin < 2 || isempty(maxLength), maxLength = 40; end

safeName = regexprep(string(textName), '[^A-Za-z0-9]+', '_');
safeName = regexprep(safeName, '^_+|_+$', '');

if strlength(safeName) > maxLength
    codes = double(char(safeName));
    h = 0;
    for c = codes
        h = mod(h * 31 + c, 16^6);          % small polynomial hash, 6 hex digits
    end
    safeName = extractBefore(safeName, maxLength - 7 + 1) + "_" + string(sprintf('%06x', h));
    safeName = regexprep(safeName, '_+', '_');
end
end
