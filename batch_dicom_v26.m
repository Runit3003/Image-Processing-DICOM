% Process all DICOM images in a folder
% Runit Jain

folder = uigetdir;                          % choose the folder
if folder == 0
    return
end
resultFolder = fullfile(folder, 'results');
if ~exist(resultFolder, 'dir')
    mkdir(resultFolder);
end

files = dir(fullfile(folder, '**', '*'));   % includes subfolders

for i = 1:length(files)
    if files(i).isdir || strcmp(files(i).folder, resultFolder)
        continue                            % skip folders and old results
    end
    fileName = files(i).name;

    try
        % read the image and its details
        info = dicominfo(fullfile(files(i).folder, fileName));
        img = dicomread(info);
        if ~ismatrix(img)
            disp(['Skipped (not a grayscale slice): ' fileName])
            continue
        end

        % threshold
        grayImg = mat2gray(img);            % scale to 0-1
        mask = grayImg > 0.5;

        % clean the mask
        mask = imopen(mask, strel('disk', 2));    % remove small dots
        mask = imclose(mask, strel('disk', 5));   % close small gaps
        mask = imfill(mask, 'holes');             % fill holes

        % find edges
        edges = edge(mask, 'Canny');

        % show the result
        figure(1)
        subplot(1,3,1), imshow(grayImg), title(fileName, 'Interpreter', 'none')
        subplot(1,3,2), imshow(mask), title('Mask')
        subplot(1,3,3), imshow(edges), title('Edges')
        disp('Press any key for the next image')
        pause

        % convert to the same number type as the original
        maskOut = zeros(size(img), class(img));
        maskOut(mask) = max(img(:));
        edgeOut = zeros(size(img), class(img));
        edgeOut(edges) = max(img(:));

        % save as DICOM with the original details and a new ID
        name = [num2str(i) '_' strrep(fileName, '.dcm', '')];  % number avoids same names

        info.SOPInstanceUID = dicomuid;
        info.MediaStorageSOPInstanceUID = info.SOPInstanceUID;
        dicomwrite(maskOut, fullfile(resultFolder, [name '_mask.dcm']), info, 'CreateMode', 'Copy');

        info.SOPInstanceUID = dicomuid;
        info.MediaStorageSOPInstanceUID = info.SOPInstanceUID;
        dicomwrite(edgeOut, fullfile(resultFolder, [name '_edges.dcm']), info, 'CreateMode', 'Copy');

        disp(['Done: ' fileName])
    catch
        disp(['Could not process: ' fileName])
    end
end
