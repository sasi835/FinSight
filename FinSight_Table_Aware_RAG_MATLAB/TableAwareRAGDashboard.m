function TableAwareRAGDashboard
% TABLEAWARERAGDASHBOARD
% Minimal dark-mode interactive MATLAB UI for Table-Aware Financial RAG.
% Run from this folder: TableAwareRAGDashboard
%
% Design system (strict 5-token dark palette + 1px hairline border):
%   Background : #0E1117  (canvas)
%   Surface    : #171C26  (header, cards, inputs, table rows, plot canvas)
%   Text       : #ECF0F7  (primary copy & figures)
%   Muted      : #919EB4  (labels, metadata, inactive states)
%   Accent     : #3B90F6  (CTAs, active indicators, focal data only)
%   Border     : #2A3241  (1px hairline dividers)
%
% Spacing: 8px rhythm (8 / 16 / 24).
% Type   : Sans-serif (Arial) + tabular monospace for metrics/traces.
% States : Default, hover tooltips, active focus, skeleton loading, empty, error.
%
% Standalone scope: bundled CSV is synthetic demonstration data.
% Does not execute LayoutLMv3, ColBERT, or an LLM.

    appDir = fileparts(mfilename('fullpath'));
    demoFile = fullfile(appDir,'financial_evidence_dataset.csv');
    activeFileName = 'financial_evidence_dataset.csv';

    % ---------------- 5-Token Dark Design System ----------------
    C_BG     = [0.055 0.067 0.090]; % #0E1117 background
    C_SURF   = [0.090 0.110 0.149]; % #171C26 surface
    C_TEXT   = [0.925 0.941 0.969]; % #ECF0F7 primary text
    C_MUTED  = [0.569 0.620 0.706]; % #919EB4 muted text
    C_ACCENT = [0.231 0.565 0.965]; % #3B90F6 accent (CTAs / active only)
    C_BORDER = [0.165 0.196 0.255]; % #2A3241 1px hairline border

    % Restrained chart series (accent first, then neutral luminance steps)
    C_SERIES = [ ...
        0.231 0.565 0.965; ... % accent blue (focal)
        0.745 0.784 0.847; ... % light slate
        0.541 0.592 0.678; ... % mid slate
        0.376 0.424 0.506; ... % dim slate
        0.847 0.875 0.918; ... % near-white slate
        0.459 0.510 0.592];    % cool gray
    LINE_STYLES = {'-','--','-.',':','-','--'};
    MARKERS     = {'o','s','^','d','v','o'};

    FONT_SANS = 'Arial';
    if ispc
        FONT_MONO = 'Consolas';
    else
        FONT_MONO = 'Monospaced';
    end

    % ---------------- Responsive Main Window ----------------
    scr = get(0,'ScreenSize');
    fw = min(1400, max(1024, scr(3) - 64));
    fh = min(860, max(640, scr(4) - 88));
    fx = max(16, round((scr(3) - fw) / 2));
    fy = max(24, round((scr(4) - fh) / 2));

    fig = uifigure('Name','FinSight', ...
        'Position',[fx fy fw fh], 'Color',C_BG);
    fig.AutoResizeChildren = 'off';

    % ---------------- App Root Grid ----------------
    main = makeGrid(fig,[2 1],C_BG);
    main.RowHeight = {64,'1x'};
    main.Padding = [0 0 0 0];
    main.RowSpacing = 0;

    % ---------------- Skeleton Loading Screen ----------------
    splashBg = uipanel(fig,'BorderType','none','BackgroundColor',C_BG, ...
        'Position',[0 0 fw fh]);
    spg = makeGrid(splashBg,[4 1],C_BG);
    spg.RowHeight = {64,104,'1x',48};
    spg.Padding = [0 0 0 0];
    spg.RowSpacing = 0;

    % Skeleton header bar
    spHead = makeBorderPanel(spg,C_SURF);
    sphg = makeGrid(spHead,[1 3],C_SURF);
    sphg.ColumnWidth = {160,'1x',200};
    sphg.Padding = [24 16 24 16];
    sphg.ColumnSpacing = 16;
    uilabel(sphg,'Text','FINSIGHT','FontName',FONT_SANS,'FontSize',18, ...
        'FontWeight','bold','FontColor',C_TEXT);
    uilabel(sphg,'Text','Initializing workspace...', ...
        'FontName',FONT_SANS,'FontSize',11,'FontColor',C_MUTED, ...
        'HorizontalAlignment','center');
    loadPctLbl = uilabel(sphg,'Text','0%', ...
        'FontName',FONT_MONO,'FontSize',12,'FontWeight','bold', ...
        'FontColor',C_ACCENT,'HorizontalAlignment','right');

    % Skeleton KPI row (4 hairline cards matching Overview rhythm)
    spKpi = makeGrid(spg,[1 4],C_BG);
    spKpi.Padding = [24 24 24 8];
    spKpi.ColumnSpacing = 16;
    for ki = 1:4
        kc = makeBorderPanel(spKpi,C_SURF);
        kg = makeGrid(kc,[2 1],C_SURF);
        kg.RowHeight = {10,18};
        kg.Padding = [16 16 16 16]; kg.RowSpacing = 8;
        makeSkelBlock(kg,0.45,C_BORDER);
        makeSkelBlock(kg,0.28,C_BORDER);
    end

    % Skeleton 12-col split body (8 cols chart | 4 cols inspector)
    spBody = makeGrid(spg,[1 2],C_BG);
    spBody.ColumnWidth = {'2x','1x'};
    spBody.Padding = [24 8 24 16];
    spBody.ColumnSpacing = 16;

    spChart = makeBorderPanel(spBody,C_SURF);
    spcg = makeGrid(spChart,[4 1],C_SURF);
    spcg.RowHeight = {14,10,'1x',12};
    spcg.Padding = [24 24 24 24]; spcg.RowSpacing = 16;
    makeSkelBlock(spcg,0.32,C_BORDER);
    makeSkelBlock(spcg,0.60,C_BORDER);
    uipanel(spcg,'BorderType','none','BackgroundColor',C_BG);
    makeSkelBlock(spcg,0.48,C_BORDER);

    spSide = makeBorderPanel(spBody,C_SURF);
    spsg = makeGrid(spSide,[5 1],C_SURF);
    spsg.RowHeight = {14,28,28,28,'1x'};
    spsg.Padding = [24 24 24 24]; spsg.RowSpacing = 12;
    makeSkelBlock(spsg,0.50,C_BORDER);
    makeSkelBlock(spsg,1.00,C_BG);
    makeSkelBlock(spsg,1.00,C_BG);
    makeSkelBlock(spsg,1.00,C_BG);
    uipanel(spsg,'BorderType','none','BackgroundColor',C_BG);

    % Skeleton footer progress bar (2px hairline accent fill)
    spFoot = makeBorderPanel(spg,C_SURF);
    spfg = makeGrid(spFoot,[2 1],C_SURF);
    spfg.RowHeight = {2,'1x'};
    spfg.Padding = [0 0 0 0]; spfg.RowSpacing = 0;

    barTrackW = fw;
    barTrack = uipanel(spfg,'BorderType','none','BackgroundColor',C_BORDER);
    barFill = uipanel(barTrack,'BorderType','none','BackgroundColor',C_ACCENT, ...
        'Position',[0 0 12 2]);

    spMeta = makeGrid(spfg,[1 2],C_SURF);
    spMeta.Padding = [24 8 24 8];
    loadStatusLbl = uilabel(spMeta,'Text','Starting FinSight...', ...
        'FontName',FONT_SANS,'FontSize',10,'FontColor',C_MUTED);
    loadMetaLbl = uilabel(spMeta,'Text','Table-Aware Financial RAG', ...
        'FontName',FONT_MONO,'FontSize',9,'FontColor',C_MUTED, ...
        'HorizontalAlignment','right');

    drawnow;

    try
    setLoadProgress(0.15,'Loading dataset...','financial_evidence_dataset.csv',0.10);

    if ~isfile(demoFile)
        error('TableAwareRAGDashboard:MissingDataset', ...
            'Dataset not found: %s', demoFile);
    end

    T = readEvidence(demoFile);
    sampleTbl = loadSampleQuestions(appDir);
    currentResults = T([],:);
    filteredEvidence = T;
    selectedEvidenceRow = [];
    historyLabels = string.empty(0,1);
    historyQueries = string.empty(0,1);
    historyCompanies = string.empty(0,1);
    lastQueryInfo = struct('metric',"",'company',"",'years',[],'intent',"", ...
        'rowsRetrieved',0,'status',"Ready",'topScore',0);
    activePipelineStage = 1;
    inspectorStyle = [];
    isSyncingControls = false;

    setLoadProgress(0.34,'Validating schema...', ...
        sprintf('%d rows  |  %d companies  |  %d–%d', ...
        height(T),numel(unique(T.Company)),min(T.FiscalYear),max(T.FiscalYear)),0.10);

    % =====================================================================
    % HEADER SHELL (64px, hairline bottom border, accent underline active nav)
    % =====================================================================
    top = makeBorderPanel(main,C_SURF);
    top.Layout.Row = 1;
    hg = makeGrid(top,[1 3],C_SURF);
    hg.ColumnWidth = {220,'1x',180};
    hg.Padding = [24 0 24 0];
    hg.ColumnSpacing = 16;

    titleBox = makeGrid(hg,[2 1],C_SURF);
    titleBox.Layout.Column = 1;
    titleBox.RowHeight = {24,14};
    titleBox.Padding = [0 12 0 12]; titleBox.RowSpacing = 2;
    uilabel(titleBox,'Text','FINSIGHT','FontName',FONT_SANS,'FontSize',18, ...
        'FontWeight','bold','FontColor',C_TEXT);
    uilabel(titleBox,'Text','FINANCIAL RAG','FontName',FONT_MONO,'FontSize',9, ...
        'FontColor',C_MUTED);

    navWrap = makeGrid(hg,[1 4],C_SURF);
    navWrap.Layout.Column = 2;
    navWrap.Padding = [0 0 0 0];
    navWrap.ColumnSpacing = 8;
    navLabels = {'Overview','Ask','Evidence','Data'};
    navBtns = gobjects(4,1);
    navLines = gobjects(4,1);
    for ni = 1:4
        nc = makeGrid(navWrap,[2 1],C_SURF);
        nc.RowHeight = {'1x',2};
        nc.Padding = [0 0 0 0]; nc.RowSpacing = 0;
        navBtns(ni) = uibutton(nc,'push','Text',navLabels{ni}, ...
            'FontName',FONT_SANS,'FontSize',11,'FontWeight','bold', ...
            'BackgroundColor',C_SURF,'FontColor',C_MUTED);
        navLines(ni) = uipanel(nc,'BorderType','none','BackgroundColor',C_SURF);
        bindNavButton(navBtns(ni),ni);
    end

    badgeWrap = makeGrid(hg,[1 1],C_SURF);
    badgeWrap.Layout.Column = 3;
    badgeWrap.Padding = [0 18 0 18];
    headerOriginBadge = makeBadge(badgeWrap,'DEMO DATA',false);

    % Page Host
    pageHost = makeGrid(main,[1 1],C_BG);
    pageHost.Layout.Row = 2;
    pageHost.Padding = [0 0 0 0];

    tabDash     = uipanel(pageHost,'BorderType','none','BackgroundColor',C_BG,'Visible','on');
    tabAsk      = uipanel(pageHost,'BorderType','none','BackgroundColor',C_BG,'Visible','off');
    tabEvidence = uipanel(pageHost,'BorderType','none','BackgroundColor',C_BG,'Visible','off');
    tabData     = uipanel(pageHost,'BorderType','none','BackgroundColor',C_BG,'Visible','off');
    pagePanels = [tabDash,tabAsk,tabEvidence,tabData];
    for pi = 1:4
        pagePanels(pi).Layout.Row = 1;
        pagePanels(pi).Layout.Column = 1;
    end

    setLoadProgress(0.52,'Building Overview...','KPI strip & financial explorer',0.10);

    % =====================================================================
    % VIEW 1: OVERVIEW (12-col rhythm: 4 KPI cards + 8/4 split focal chart)
    % =====================================================================
    dg = makeGrid(tabDash,[4 4],C_BG);
    dg.RowHeight = {48,96,'1x',20};
    dg.ColumnWidth = {'1x','1x','1x','1.33x'};
    dg.Padding = [24 16 24 16];
    dg.RowSpacing = 16;
    dg.ColumnSpacing = 16;

    ovHead = makeGrid(dg,[2 1],C_BG);
    ovHead.Layout.Row = 1; ovHead.Layout.Column = [1 3];
    ovHead.RowHeight = {26,16}; ovHead.Padding = [0 0 0 0]; ovHead.RowSpacing = 4;
    uilabel(ovHead,'Text','Overview','FontName',FONT_SANS,'FontSize',20, ...
        'FontWeight','bold','FontColor',C_TEXT);
    uilabel(ovHead,'Text','Indexed financial evidence, trends, and pipeline status.', ...
        'FontName',FONT_SANS,'FontSize',10,'FontColor',C_MUTED);

    ctaWrap = makeGrid(dg,[1 1],C_BG);
    ctaWrap.Layout.Row = 1; ctaWrap.Layout.Column = 4;
    ctaWrap.Padding = [0 6 0 6];
    quickLaunchBtn = makePrimaryBtn(ctaWrap,'Ask a question', ...
        @(~,~) jumpToAsk("","All companies",false),'Open grounded QA workspace');

    [~,kpi1,kpi1Sub] = makeKpiCard(dg,2,1,'RECORDS','Browse', ...
        @(~,~) jumpToExplorer("All companies","All metrics","All years"));
    [~,kpi2,kpi2Sub] = makeKpiCard(dg,2,2,'COMPANIES','Compare', ...
        @(~,~) presetOverview("All companies","Grouped Bar"));
    [~,kpi3,kpi3Sub] = makeKpiCard(dg,2,3,'YEARS','YoY %', ...
        @(~,~) presetOverview("All companies","YoY % Growth"));
    [~,kpi4,kpi4Sub] = makeKpiCard(dg,2,4,'METRICS','Inspect', ...
        @(~,~) jumpToExplorer("All companies","All metrics","All years"));

    % Focal point: Financial Explorer chart
    chartPanel = makeSectionPanel(dg,'Financial explorer');
    chartPanel.Layout.Row = 3; chartPanel.Layout.Column = [1 3];
    cpg = makeGrid(chartPanel,[3 1],C_SURF);
    cpg.RowHeight = {32,'1x',20};
    cpg.Padding = [16 16 16 16];
    cpg.RowSpacing = 12;

    ctrlBar = makeGrid(cpg,[1 7],C_SURF);
    ctrlBar.ColumnWidth = {160,136,72,72,116,72,112};
    ctrlBar.Padding = [0 0 0 0];
    ctrlBar.ColumnSpacing = 8;
    ovMetricDrop = makeDrop(ctrlBar,cellstr(unique(T.Metric,'stable')),'Revenue', ...
        @(~,~) updateOverviewChart(),'Select metric');
    ovCompanyDrop = makeDrop(ctrlBar,cellstr(["All companies";unique(T.Company,'stable')]),'All companies', ...
        @(~,~) updateOverviewChart(),'Filter company');
    ovFromYear = makeDrop(ctrlBar,cellstr(string(unique(T.FiscalYear,'sorted'))),char(string(min(T.FiscalYear))), ...
        @(~,~) updateOverviewChart(),'Start year');
    ovToYear = makeDrop(ctrlBar,cellstr(string(unique(T.FiscalYear,'sorted'))),char(string(max(T.FiscalYear))), ...
        @(~,~) updateOverviewChart(),'End year');
    ovChartType = makeDrop(ctrlBar,{'Line Trend','Grouped Bar','YoY % Growth','Indexed = 100'},'Line Trend', ...
        @(~,~) updateOverviewChart(),'Chart mode');
    ovShowLabels = uicheckbox(ctrlBar,'Text','Labels','Value',true, ...
        'FontName',FONT_SANS,'FontSize',10,'FontColor',C_MUTED, ...
        'ValueChangedFcn',@(~,~) updateOverviewChart());
    safeSetProp(ovShowLabels,'Tooltip','Toggle value labels');
    ovAskViewBtn = makeGhostBtn(ctrlBar,'Ask view',@askCurrentOverview, ...
        'Run a question matching the current chart');

    ax = uiaxes(cpg);
    styleAxes(ax);

    ovInsightLabel = uilabel(cpg,'Text','Hover data points for exact values.', ...
        'FontName',FONT_MONO,'FontSize',9,'FontColor',C_MUTED);

    % Pipeline Inspector (4 cols)
    sidePanel = makeSectionPanel(dg,'Pipeline stages');
    sidePanel.Layout.Row = 3; sidePanel.Layout.Column = 4;
    sg = makeGrid(sidePanel,[7 1],C_SURF);
    sg.RowHeight = {32,32,32,32,32,'1x',32};
    sg.Padding = [16 16 16 16];
    sg.RowSpacing = 8;

    stageBtns = gobjects(5,1);
    stageNames = { ...
        '01  Evidence store', ...
        '02  Query parser', ...
        '03  Lexical ranker', ...
        '04  Deterministic math', ...
        '05  Citation check'};
    for si = 1:5
        stageBtns(si) = uibutton(sg,'push','Text',stageNames{si}, ...
            'HorizontalAlignment','left','FontName',FONT_MONO,'FontSize',10, ...
            'BackgroundColor',C_BG,'FontColor',C_MUTED);
        bindStageButton(stageBtns(si),si);
    end

    stageDetailArea = makeTextArea(sg,{''},10,FONT_SANS);
    stageActionBtn = makeGhostBtn(sg,'Open Data',@openStageTab,'Jump to stage view');

    ovFooterNote = uilabel(dg, ...
        'Text','Synthetic demonstration corpus. Import your own CSV or XLSX in Data for custom filings.', ...
        'FontName',FONT_SANS,'FontSize',9,'FontColor',C_MUTED);
    ovFooterNote.Layout.Row = 4; ovFooterNote.Layout.Column = [1 4];

    setLoadProgress(0.70,'Building Ask workspace...','Parser, trace & evidence chart',0.10);

    % =====================================================================
    % VIEW 2: ASK FINANCIAL DATA (Split pane: Answer | Evidence & History)
    % =====================================================================
    qg = makeGrid(tabAsk,[4 2],C_BG);
    qg.RowHeight = {144,'1x',96,20};
    qg.ColumnWidth = {'1.1x','0.9x'};
    qg.Padding = [24 16 24 16];
    qg.RowSpacing = 16;
    qg.ColumnSpacing = 16;

    askPanel = makeSectionPanel(qg,'Question');
    askPanel.Layout.Row = 1; askPanel.Layout.Column = [1 2];
    aq = makeGrid(askPanel,[3 1],C_SURF);
    aq.RowHeight = {34,24,28};
    aq.Padding = [16 12 16 12];
    aq.RowSpacing = 8;

    aqTop = makeGrid(aq,[1 4],C_SURF);
    aqTop.ColumnWidth = {'1x',168,112,80};
    aqTop.Padding = [0 0 0 0]; aqTop.ColumnSpacing = 8;
    questionField = makeEdit(aqTop, ...
        'Ask a financial question (e.g. Apex Technologies revenue growth 2023 to 2025)', ...
        11,@previewQuestionLive,@questionSubmitted,'Press Enter or click Analyze');
    companyDrop = makeDrop(aqTop,cellstr(["All companies";unique(T.Company,'stable')]),'All companies', ...
        @companyChanged,'Filter company scope');
    askButton = makePrimaryBtn(aqTop,'Analyze',@askQuestion, ...
        'Retrieve evidence, calculate, and verify citations');
    clearButton = makeGhostBtn(aqTop,'Clear',@clearAnswer,'Clear query and results');

    parseStrip = makeGrid(aq,[1 5],C_SURF);
    parseStrip.ColumnWidth = {80,'1x','1x','0.85x','0.75x'};
    parseStrip.Padding = [0 0 0 0]; parseStrip.ColumnSpacing = 8;
    uilabel(parseStrip,'Text','PARSED','FontName',FONT_MONO,'FontSize',9, ...
        'FontWeight','bold','FontColor',C_MUTED);
    pillCompany = makePill(parseStrip,'Company: Auto');
    pillMetric  = makePill(parseStrip,'Metric: —');
    pillYears   = makePill(parseStrip,'Years: Auto');
    pillIntent  = makePill(parseStrip,'Intent: —');

    sampleBar = makeGrid(aq,[1 6],C_SURF);
    sampleBar.ColumnWidth = {80,'1x','1x','1x',216,88};
    sampleBar.Padding = [0 0 0 0]; sampleBar.ColumnSpacing = 8;
    uilabel(sampleBar,'Text','SAMPLES','FontName',FONT_MONO,'FontSize',9, ...
        'FontWeight','bold','FontColor',C_MUTED);
    chipPrompts = { ...
        'Revenue growth 2023–25', ...
        'Net income 2022 vs 2025', ...
        'Total assets 2023–25'};
    chipQueries = { ...
        'What was the revenue growth for Apex Technologies from 2023 to 2025?', ...
        'Compare net income for all companies in 2022 and 2025', ...
        'What was the difference in total assets for Crescent Energy from 2023 to 2025?'};
    for ci = 1:3
        cBtn = makeGhostBtn(sampleBar,chipPrompts{ci},[],chipQueries{ci});
        bindChipButton(cBtn,chipQueries{ci});
    end
    sampleLabels = buildSampleLabels(sampleTbl);
    sampleDrop = makeDrop(sampleBar,cellstr(sampleLabels),char(sampleLabels(1)), ...
        [],'Select prompt from sample_questions.csv');
    makeGhostBtn(sampleBar,'Run sample',@runSelectedSample,'Run selected sample question');

    % Left pane: Grounded Answer + underline sub-tabs (Trace / Chart)
    answerPanel = makeSectionPanel(qg,'Answer');
    answerPanel.Layout.Row = 2; answerPanel.Layout.Column = 1;
    an = makeGrid(answerPanel,[3 1],C_SURF);
    an.RowHeight = {104,32,'1x'};
    an.Padding = [16 16 16 16];
    an.RowSpacing = 12;

    ansTop = makeGrid(an,[2 2],C_SURF);
    ansTop.RowHeight = {22,'1x'}; ansTop.ColumnWidth = {120,'1x'};
    ansTop.Padding = [0 0 0 0]; ansTop.RowSpacing = 8; ansTop.ColumnSpacing = 8;
    verifyBadge = makeBadge(ansTop,'READY',false);
    ansMetaLabel = uilabel(ansTop,'Text','Enter a question or select a sample.', ...
        'FontName',FONT_MONO,'FontSize',9,'FontColor',C_MUTED);
    answerArea = makeTextArea(ansTop, ...
        {'Grounded answers appear here with verified values and source coordinates.'},12,FONT_SANS);
    safeSetProp(answerArea,'FontWeight','bold');
    answerArea.Layout.Row = 2; answerArea.Layout.Column = [1 2];

    leftSubNav = makeGrid(an,[1 2],C_SURF);
    leftSubNav.ColumnWidth = {160,128};
    leftSubNav.Padding = [0 0 0 0]; leftSubNav.ColumnSpacing = 8;
    leftTabBtns = gobjects(2,1);
    leftTabLines = gobjects(2,1);
    leftSubNames = {'Trace & citations','Evidence chart'};
    for li = 1:2
        lc = makeGrid(leftSubNav,[2 1],C_SURF);
        lc.RowHeight = {'1x',2}; lc.Padding = [0 0 0 0]; lc.RowSpacing = 0;
        leftTabBtns(li) = uibutton(lc,'push','Text',leftSubNames{li}, ...
            'FontName',FONT_SANS,'FontSize',10,'FontWeight','bold', ...
            'BackgroundColor',C_SURF,'FontColor',C_MUTED);
        leftTabLines(li) = uipanel(lc,'BorderType','none','BackgroundColor',C_SURF);
    end

    leftSubHost = makeGrid(an,[1 1],C_SURF);
    leftSubHost.Padding = [0 0 0 0];
    subTabTrace = uipanel(leftSubHost,'BorderType','none','BackgroundColor',C_SURF,'Visible','on');
    subTabChart = uipanel(leftSubHost,'BorderType','none','BackgroundColor',C_SURF,'Visible','off');
    subTabTrace.Layout.Row = 1; subTabTrace.Layout.Column = 1;
    subTabChart.Layout.Row = 1; subTabChart.Layout.Column = 1;
    leftSubPanels = [subTabTrace,subTabChart];
    bindSubTab(leftTabBtns,leftTabLines,leftSubPanels,1);
    bindSubTab(leftTabBtns,leftTabLines,leftSubPanels,2);
    setSubTab(leftTabBtns,leftTabLines,leftSubPanels,1);

    tcg = makeGrid(subTabTrace,[2 1],C_SURF);
    tcg.RowHeight = {'0.9x','1.1x'}; tcg.Padding = [0 0 0 0]; tcg.RowSpacing = 8;
    calcArea = makeTextArea(tcg,{'CALCULATION TRACE';'No calculation yet.'},10,FONT_MONO);
    citeArea = makeTextArea(tcg,{'CITATIONS';'No citations yet.'},10,FONT_MONO);

    chg = makeGrid(subTabChart,[1 1],C_SURF); chg.Padding = [0 0 0 0];
    askAx = uiaxes(chg);
    styleAxes(askAx);
    title(askAx,'Run a query to plot evidence','Color',C_MUTED,'FontWeight','normal');

    % Right pane: Evidence + History
    resultPanel = makeSectionPanel(qg,'Evidence');
    resultPanel.Layout.Row = 2; resultPanel.Layout.Column = 2;
    rpGrid = makeGrid(resultPanel,[2 1],C_SURF);
    rpGrid.RowHeight = {32,'1x'}; rpGrid.Padding = [16 16 16 16]; rpGrid.RowSpacing = 12;

    rightSubNav = makeGrid(rpGrid,[1 2],C_SURF);
    rightSubNav.ColumnWidth = {144,128};
    rightSubNav.Padding = [0 0 0 0]; rightSubNav.ColumnSpacing = 8;
    rightTabBtns = gobjects(2,1);
    rightTabLines = gobjects(2,1);
    rightSubNames = {'Retrieved rows','History (0)'};
    for ri = 1:2
        rc = makeGrid(rightSubNav,[2 1],C_SURF);
        rc.RowHeight = {'1x',2}; rc.Padding = [0 0 0 0]; rc.RowSpacing = 0;
        rightTabBtns(ri) = uibutton(rc,'push','Text',rightSubNames{ri}, ...
            'FontName',FONT_SANS,'FontSize',10,'FontWeight','bold', ...
            'BackgroundColor',C_SURF,'FontColor',C_MUTED);
        rightTabLines(ri) = uipanel(rc,'BorderType','none','BackgroundColor',C_SURF);
    end

    rightSubHost = makeGrid(rpGrid,[1 1],C_SURF);
    rightSubHost.Padding = [0 0 0 0];
    subTabEv   = uipanel(rightSubHost,'BorderType','none','BackgroundColor',C_SURF,'Visible','on');
    subTabHist = uipanel(rightSubHost,'BorderType','none','BackgroundColor',C_SURF,'Visible','off');
    subTabEv.Layout.Row = 1; subTabEv.Layout.Column = 1;
    subTabHist.Layout.Row = 1; subTabHist.Layout.Column = 1;
    rightSubPanels = [subTabEv,subTabHist];
    bindSubTab(rightTabBtns,rightTabLines,rightSubPanels,1);
    bindSubTab(rightTabBtns,rightTabLines,rightSubPanels,2);
    setSubTab(rightTabBtns,rightTabLines,rightSubPanels,1);

    evg = makeGrid(subTabEv,[3 1],C_SURF);
    evg.RowHeight = {'1x',40,32}; evg.Padding = [0 0 0 0]; evg.RowSpacing = 8;
    resultTable = makeTable(evg,table(),10,@selectResultRow);
    resultDetailLbl = uilabel(evg, ...
        'Text','No rows retrieved yet. Select a row after running a query to inspect its cell coordinate.', ...
        'FontName',FONT_MONO,'FontSize',9,'FontColor',C_MUTED,'BackgroundColor',C_BG);
    safeSetProp(resultDetailLbl,'WordWrap','on');

    evBtnBar = makeGrid(evg,[1 3],C_SURF);
    evBtnBar.Padding = [0 0 0 0]; evBtnBar.ColumnSpacing = 8;
    inspectResultBtn = makeGhostBtn(evBtnBar,'Inspect row',@inspectSelectedResult,'Open in Evidence Explorer');
    inspectResultBtn.Enable = 'off';
    exportResultsBtn = makeGhostBtn(evBtnBar,'Export CSV',@exportRetrievedEvidence,'Save retrieved evidence');
    exportResultsBtn.Enable = 'off';
    askCopyBtn = makeGhostBtn(evBtnBar,'Copy answer',@copyCurrentAnswer,'Copy answer text');
    askCopyBtn.Enable = 'off';

    hgTab = makeGrid(subTabHist,[2 1],C_SURF);
    hgTab.RowHeight = {'1x',32}; hgTab.Padding = [0 0 0 0]; hgTab.RowSpacing = 8;
    historyList = uilistbox(hgTab,'Items',{},'FontName',FONT_MONO,'FontSize',9, ...
        'ValueChangedFcn',@replayHistoryItem);
    safeSetProp(historyList,'BackgroundColor',C_BG);
    safeSetProp(historyList,'FontColor',C_TEXT);
    safeSetProp(historyList,'Tooltip','Select a previous query to re-run');
    makeGhostBtn(hgTab,'Clear history',@clearHistory,'Clear session query history');

    tracePanel = makeSectionPanel(qg,'Retrieval log');
    tracePanel.Layout.Row = 3; tracePanel.Layout.Column = [1 2];
    tg = makeGrid(tracePanel,[1 1],C_SURF); tg.Padding = [16 8 16 8];
    statusArea = makeTextArea(tg, ...
        {'Ready. Lexical matching, deterministic MATLAB arithmetic, and cell coordinate verification.'},10,FONT_MONO);

    askNote = uilabel(qg,'Text','Standalone prototype — no external LLM calls.', ...
        'FontName',FONT_SANS,'FontSize',9,'FontColor',C_MUTED);
    askNote.Layout.Row = 4; askNote.Layout.Column = [1 2];

    setLoadProgress(0.86,'Building Evidence & Data views...','Filters, coordinate matrix & health table',0.10);

    % =====================================================================
    % VIEW 3: EVIDENCE EXPLORER (Split pane: Table | Inspector)
    % =====================================================================
    eg = makeGrid(tabEvidence,[3 1],C_BG);
    eg.RowHeight = {64,32,'1x'};
    eg.Padding = [24 16 24 16];
    eg.RowSpacing = 12;

    filterPanel = makeBorderPanel(eg,C_SURF);
    fg = makeGrid(filterPanel,[1 7],C_SURF);
    fg.ColumnWidth = {152,168,104,176,'1x',72,104};
    fg.Padding = [16 16 16 16]; fg.ColumnSpacing = 8;
    companyFilter = makeDrop(fg,cellstr(["All companies";unique(T.Company,'stable')]),'All companies', ...
        @(~,~) applyEvidenceFilter(),'Filter company');
    metricFilter = makeDrop(fg,cellstr(["All metrics";unique(T.Metric,'stable')]),'All metrics', ...
        @(~,~) applyEvidenceFilter(),'Filter metric');
    yearFilter = makeDrop(fg,cellstr(["All years";string(unique(T.FiscalYear,'sorted'))]),'All years', ...
        @(~,~) applyEvidenceFilter(),'Filter year');
    sectionFilter = makeDrop(fg,cellstr(["All statements";unique(T.TableTitle,'stable')]),'All statements', ...
        @(~,~) applyEvidenceFilter(),'Filter statement');
    searchFilter = makeEdit(fg,'Search company, metric, row, or cell...',10, ...
        @liveSearchEvidence,@(~,~) applyEvidenceFilter(),'Live filter');
    makeGhostBtn(fg,'Reset',@resetEvidenceFilters,'Reset all filters');
    makePrimaryBtn(fg,'Export CSV',@exportFilteredEvidence,'Export filtered rows');

    evSummaryLbl = uilabel(eg,'Text','', ...
        'FontName',FONT_MONO,'FontSize',10,'FontColor',C_MUTED,'BackgroundColor',C_SURF);

    evSplit = makeGrid(eg,[1 2],C_BG);
    evSplit.ColumnWidth = {'1.55x','1x'};
    evSplit.Padding = [0 0 0 0]; evSplit.ColumnSpacing = 16;

    evTablePanel = makeSectionPanel(evSplit,'Records');
    etg = makeGrid(evTablePanel,[1 1],C_SURF); etg.Padding = [8 8 8 8];
    evidenceTable = makeTable(etg,T,10,@selectEvidence);
    evidenceTable.ColumnName = T.Properties.VariableNames;

    inspPanel = makeSectionPanel(evSplit,'Source inspector');
    ipg = makeGrid(inspPanel,[4 1],C_SURF);
    ipg.RowHeight = {128,'0.95x','1.05x',32};
    ipg.Padding = [16 16 16 16]; ipg.RowSpacing = 12;

    inspMetaArea = makeTextArea(ipg, ...
        {'Select any row to inspect filing metadata and coordinates.'},10,FONT_MONO);

    coordPanel = makeSectionPanel(ipg,'Table coordinate preview');
    cpg2 = makeGrid(coordPanel,[1 1],C_SURF); cpg2.Padding = [8 8 8 8];
    coordTable = makeTable(cpg2,table(),9,[]);

    inspAx = uiaxes(ipg);
    styleAxes(inspAx);
    title(inspAx,'Metric trend','Color',C_MUTED,'FontWeight','normal');

    inspBtnBar = makeGrid(ipg,[1 2],C_SURF);
    inspBtnBar.Padding = [0 0 0 0]; inspBtnBar.ColumnSpacing = 8;
    inspAskBtn = makePrimaryBtn(inspBtnBar,'Ask metric',@askFromInspector,'Query selected metric');
    inspAskBtn.Enable = 'off';
    inspOverviewBtn = makeGhostBtn(inspBtnBar,'Open chart',@plotFromInspector,'Plot in Overview');
    inspOverviewBtn.Enable = 'off';

    % =====================================================================
    % VIEW 4: DATASET MANAGER (Balanced 2-column grid)
    % =====================================================================
    mg = makeGrid(tabData,[4 2],C_BG);
    mg.RowHeight = {112,216,'1x',20};
    mg.ColumnWidth = {'1.05x','0.95x'};
    mg.Padding = [24 16 24 16];
    mg.RowSpacing = 16; mg.ColumnSpacing = 16;

    infoPanel = makeSectionPanel(mg,'Active dataset');
    infoPanel.Layout.Row = 1; infoPanel.Layout.Column = 1;
    ig = makeGrid(infoPanel,[3 1],C_SURF); ig.RowHeight = {24,20,18};
    ig.Padding = [16 12 16 12]; ig.RowSpacing = 4;
    datasetName = uilabel(ig,'Text',activeFileName,'FontName',FONT_MONO, ...
        'FontSize',12,'FontWeight','bold','FontColor',C_TEXT);
    datasetStats = uilabel(ig,'Text','','FontName',FONT_MONO,'FontSize',10,'FontColor',C_MUTED);
    datasetOriginInfo = uilabel(ig,'Text','','FontName',FONT_MONO,'FontSize',9,'FontColor',C_MUTED);

    importPanel = makeSectionPanel(mg,'Actions');
    importPanel.Layout.Row = 1; importPanel.Layout.Column = 2;
    ip = makeGrid(importPanel,[2 2],C_SURF);
    ip.RowHeight = {32,32}; ip.Padding = [16 12 16 12];
    ip.RowSpacing = 8; ip.ColumnSpacing = 8;
    makePrimaryBtn(ip,'Import CSV / XLSX',@importDataset,'Import custom evidence dataset');
    makeGhostBtn(ip,'Export active CSV',@exportActiveDataset,'Export loaded dataset');
    makeGhostBtn(ip,'Template CSV',@saveTemplateCSV,'Save blank template with required schema');
    makeGhostBtn(ip,'Reset demo data',@resetToDemo,'Reload bundled synthetic dataset');

    covPanel = makeSectionPanel(mg,'Coverage');
    covPanel.Layout.Row = 2; covPanel.Layout.Column = 1;
    cvg = makeGrid(covPanel,[2 1],C_SURF); cvg.RowHeight = {28,'1x'};
    cvg.Padding = [16 12 16 12]; cvg.RowSpacing = 8;
    covModeDrop = makeDrop(cvg, ...
        {'Records by Company','Records by Statement','Records by Fiscal Year'}, ...
        'Records by Company',@(~,~) updateCoverageChart(),'Coverage breakdown');
    covAx = uiaxes(cvg);
    styleAxes(covAx);

    schemaPanel = makeSectionPanel(mg,'Schema health');
    schemaPanel.Layout.Row = 2; schemaPanel.Layout.Column = 2;
    shg = makeGrid(schemaPanel,[1 1],C_SURF); shg.Padding = [8 8 8 8];
    schemaTable = makeTable(shg,table(),9,[]);

    previewPanel = makeSectionPanel(mg,'Records preview');
    previewPanel.Layout.Row = 3; previewPanel.Layout.Column = [1 2];
    pvg = makeGrid(previewPanel,[2 1],C_SURF); pvg.RowHeight = {32,'1x'};
    pvg.Padding = [16 12 16 12]; pvg.RowSpacing = 8;
    pvBar = makeGrid(pvg,[1 2],C_SURF); pvBar.ColumnWidth = {320,'1x'}; pvBar.Padding = [0 0 0 0];
    dataSearchField = makeEdit(pvBar,'Search preview rows...',10, ...
        @liveSearchDataset,@(~,~) updateDatasetPreview(string(dataSearchField.Value)), ...
        'Filter preview rows');
    dataPreviewCount = uilabel(pvBar,'Text','','FontName',FONT_MONO,'FontSize',9, ...
        'FontColor',C_MUTED,'HorizontalAlignment','right');
    datasetTable = makeTable(pvg,T,10,[]);

    managerNote = uilabel(mg, ...
        'Text','Required columns: Company, FiscalYear, Section, TableTitle, Metric, RowLabel, ColumnHeader, Value, Unit, Currency, Page, Cell.', ...
        'FontName',FONT_MONO,'FontSize',9,'FontColor',C_MUTED);
    managerNote.Layout.Row = 4; managerNote.Layout.Column = [1 2];

    % ---------------- Initial Render ----------------
    setLoadProgress(0.96,'Rendering charts...','Finalizing layout',0.12);
    refreshDashboard();
    selectPipelineStage(1);
    applyEvidenceFilter();
    setActivePage(1);

    setLoadProgress(1.00,'Ready',sprintf('%d records loaded',height(T)),0.16);
    if isgraphics(splashBg), delete(splashBg); end
    drawnow;

    catch ME
        reportText = getReport(ME,'extended','hyperlinks','off');
        fprintf(2,'\n[FinSight Error]\n%s\n',reportText);
        try
            delete(fig.Children);
            egErr = makeGrid(fig,[2 1],C_BG);
            egErr.RowHeight = {40,'1x'};
            egErr.Padding = [24 24 24 24]; egErr.RowSpacing = 8;
            uilabel(egErr,'Text','FinSight failed to initialize UI', ...
                'FontName',FONT_SANS,'FontSize',16,'FontWeight','bold','FontColor',C_TEXT);
            errArea = makeTextArea(egErr,cellstr(splitlines(string(reportText))),10,FONT_MONO);
            safeSetProp(errArea,'WordWrap','on');
        catch
        end
    end

    % =====================================================================
    % DESIGN SYSTEM COMPONENT HELPERS
    % =====================================================================
    function setLoadProgress(frac,statusTxt,metaTxt,pauseSec)
        frac = max(0.02,min(1,frac));
        if isgraphics(loadStatusLbl), loadStatusLbl.Text = statusTxt; end
        if isgraphics(loadMetaLbl), loadMetaLbl.Text = metaTxt; end
        if isgraphics(loadPctLbl), loadPctLbl.Text = sprintf('%d%%',round(100*frac)); end
        if isgraphics(barFill)
            barFill.Position = [0 0 max(12,round(barTrackW*frac)) 2];
        end
        drawnow;
        if pauseSec > 0, pause(pauseSec); end
    end

    function g = makeGrid(parent,sz,bg)
        g = uigridlayout(parent,sz);
        safeSetProp(g,'BackgroundColor',bg);
    end

    function p = makeBorderPanel(parent,bg)
        p = uipanel(parent,'BorderType','line','BackgroundColor',bg);
        safeSetProp(p,'BorderColor',C_BORDER);
        safeSetProp(p,'HighlightColor',C_BORDER);
    end

    function p = makeSectionPanel(parent,titleTxt)
        p = uipanel(parent,'Title',char(titleTxt),'FontName',FONT_SANS, ...
            'FontSize',10,'FontWeight','bold','BackgroundColor',C_SURF, ...
            'ForegroundColor',C_MUTED,'BorderType','line');
        safeSetProp(p,'BorderColor',C_BORDER);
        safeSetProp(p,'HighlightColor',C_BORDER);
    end

    function makeSkelBlock(parent,widthFrac,col)
        rowG = makeGrid(parent,[1 2],C_SURF);
        rowG.Padding = [0 0 0 0]; rowG.ColumnSpacing = 0;
        if widthFrac >= 0.99
            rowG.ColumnWidth = {'1x',0};
        else
            rowG.ColumnWidth = {sprintf('%.2fx',widthFrac),sprintf('%.2fx',1-widthFrac)};
        end
        uipanel(rowG,'BorderType','none','BackgroundColor',col);
        uipanel(rowG,'BorderType','none','BackgroundColor',C_SURF);
    end

    function b = makePrimaryBtn(parent,txt,cb,tip)
        b = uibutton(parent,'push','Text',char(txt),'FontName',FONT_SANS, ...
            'FontSize',10,'FontWeight','bold','BackgroundColor',C_ACCENT, ...
            'FontColor',C_BG);
        if ~isempty(cb), b.ButtonPushedFcn = cb; end
        if nargin >= 4 && strlength(string(tip)) > 0
            safeSetProp(b,'Tooltip',tip);
        end
    end

    function b = makeGhostBtn(parent,txt,cb,tip)
        b = uibutton(parent,'push','Text',char(txt),'FontName',FONT_SANS, ...
            'FontSize',10,'FontWeight','normal','BackgroundColor',C_BG, ...
            'FontColor',C_TEXT);
        if ~isempty(cb), b.ButtonPushedFcn = cb; end
        if nargin >= 4 && strlength(string(tip)) > 0
            safeSetProp(b,'Tooltip',tip);
        end
    end

    function dd = makeDrop(parent,items,val,cb,tip)
        dd = uidropdown(parent,'Items',items,'Value',val, ...
            'FontName',FONT_SANS,'FontSize',10);
        safeSetProp(dd,'BackgroundColor',C_BG);
        safeSetProp(dd,'FontColor',C_TEXT);
        if ~isempty(cb), dd.ValueChangedFcn = cb; end
        if nargin >= 5 && strlength(string(tip)) > 0
            safeSetProp(dd,'Tooltip',tip);
        end
    end

    function ef = makeEdit(parent,ph,fs,changingCb,changedCb,tip)
        ef = uieditfield(parent,'text','Placeholder',ph, ...
            'FontName',FONT_SANS,'FontSize',fs);
        safeSetProp(ef,'BackgroundColor',C_BG);
        safeSetProp(ef,'FontColor',C_TEXT);
        if ~isempty(changingCb), ef.ValueChangingFcn = changingCb; end
        if ~isempty(changedCb), ef.ValueChangedFcn = changedCb; end
        if nargin >= 6 && strlength(string(tip)) > 0
            safeSetProp(ef,'Tooltip',tip);
        end
    end

    function ta = makeTextArea(parent,val,fs,fontName)
        ta = uitextarea(parent,'Editable','off','Value',val, ...
            'FontName',fontName,'FontSize',fs);
        safeSetProp(ta,'BackgroundColor',C_BG);
        safeSetProp(ta,'FontColor',C_TEXT);
    end

    function tbl = makeTable(parent,data,fs,selectCb)
        tbl = uitable(parent,'Data',data,'FontName',FONT_MONO, ...
            'FontSize',fs,'RowName',{});
        safeSetProp(tbl,'BackgroundColor',[C_SURF; C_BG]);
        safeSetProp(tbl,'ForegroundColor',C_TEXT);
        safeSetColumnSortable(tbl,true);
        if ~isempty(selectCb), tbl.CellSelectionCallback = selectCb; end
    end

    function lbl = makeBadge(parent,txt,isActive)
        lbl = uilabel(parent,'Text',char(txt),'FontName',FONT_MONO,'FontSize',9, ...
            'FontWeight','bold','HorizontalAlignment','center','BackgroundColor',C_BG);
        if isActive
            lbl.FontColor = C_ACCENT;
        else
            lbl.FontColor = C_MUTED;
        end
    end

    function lbl = makePill(parent,txt)
        lbl = uilabel(parent,'Text',char(txt),'FontName',FONT_MONO,'FontSize',9, ...
            'HorizontalAlignment','center','BackgroundColor',C_BG,'FontColor',C_MUTED);
    end

    function [p,lbl,btn] = makeKpiCard(parent,row,col,heading,actionTxt,actionFcn)
        p = makeBorderPanel(parent,C_SURF);
        p.Layout.Row = row; p.Layout.Column = col;
        g = makeGrid(p,[3 1],C_SURF);
        g.RowHeight = {16,'1x',24};
        g.Padding = [16 12 16 12]; g.RowSpacing = 4;
        uilabel(g,'Text',heading,'FontName',FONT_MONO,'FontSize',9, ...
            'FontWeight','bold','FontColor',C_MUTED);
        lbl = uilabel(g,'Text','0','FontName',FONT_MONO,'FontSize',22, ...
            'FontWeight','bold','FontColor',C_TEXT);
        btn = uibutton(g,'push','Text',actionTxt,'FontName',FONT_SANS,'FontSize',9, ...
            'BackgroundColor',C_BG,'FontColor',C_MUTED,'HorizontalAlignment','left', ...
            'ButtonPushedFcn',actionFcn);
    end

    function styleAxes(a)
        a.FontName = FONT_MONO;
        a.FontSize = 9;
        a.Box = 'off';
        a.Color = C_SURF;
        a.XColor = C_MUTED;
        a.YColor = C_MUTED;
        a.GridColor = C_BORDER;
        a.GridAlpha = 0.65;
        safeSetProp(a,'BackgroundColor',C_SURF);
    end

    function styleLegend(a)
        try
            lg = legend(a,'Location','northwest','Interpreter','none');
            if ~isempty(lg)
                safeSetProp(lg,'TextColor',C_TEXT);
                safeSetProp(lg,'Color',C_BG);
                safeSetProp(lg,'EdgeColor',C_BORDER);
                safeSetProp(lg,'FontName',FONT_SANS);
            end
        catch
        end
    end

    function bindNavButton(btn,idx)
        btn.ButtonPushedFcn = @(~,~) setActivePage(idx);
    end

    function bindSubTab(btns,lines,panels,idx)
        btns(idx).ButtonPushedFcn = @(~,~) setSubTab(btns,lines,panels,idx);
    end

    function bindStageButton(btn,stageIdx)
        btn.ButtonPushedFcn = @(~,~) selectPipelineStage(stageIdx);
    end

    function bindChipButton(btn,qText)
        btn.ButtonPushedFcn = @(~,~) runSampleQuery(qText,"All companies");
    end

    function setActivePage(idx)
        for ii = 1:numel(pagePanels)
            if ii == idx
                pagePanels(ii).Visible = 'on';
                navBtns(ii).FontColor = C_TEXT;
                navLines(ii).BackgroundColor = C_ACCENT;
            else
                pagePanels(ii).Visible = 'off';
                navBtns(ii).FontColor = C_MUTED;
                navLines(ii).BackgroundColor = C_SURF;
            end
        end
        drawnow;
    end

    function setSubTab(btns,lines,panels,idx)
        for ii = 1:numel(panels)
            if ii == idx
                panels(ii).Visible = 'on';
                btns(ii).FontColor = C_TEXT;
                lines(ii).BackgroundColor = C_ACCENT;
            else
                panels(ii).Visible = 'off';
                btns(ii).FontColor = C_MUTED;
                lines(ii).BackgroundColor = C_SURF;
            end
        end
    end

    function setBadgeState(lbl,txt,isAccent)
        lbl.Text = char(txt);
        lbl.BackgroundColor = C_BG;
        if isAccent
            lbl.FontColor = C_ACCENT;
        else
            lbl.FontColor = C_MUTED;
        end
    end

    % =====================================================================
    % DATA REFRESH & OVERVIEW
    % =====================================================================
    function refreshDashboard()
        isSyncingControls = true;
        companies = unique(T.Company,'stable');
        metrics = unique(T.Metric,'stable');
        years = unique(T.FiscalYear,'sorted');
        tables = unique(T.TableTitle,'stable');

        kpi1.Text = string(height(T));
        kpi2.Text = string(numel(companies));
        kpi3.Text = sprintf('%d–%d',min(years),max(years));
        kpi4.Text = string(numel(metrics));
        kpi1Sub.Text = sprintf('Browse %d rows',height(T));
        kpi2Sub.Text = sprintf('Compare %d',numel(companies));
        kpi3Sub.Text = sprintf('YoY %d yrs',numel(years));
        kpi4Sub.Text = sprintf('Inspect %d',numel(metrics));

        originTxt = detectOriginLabel(T);
        setBadgeState(headerOriginBadge,originTxt,originTxt ~= "DEMO DATA");
        datasetOriginInfo.Text = sprintf('Provenance: %s',originTxt);

        syncDropdown(ovMetricDrop,metrics,'Revenue');
        syncDropdown(ovCompanyDrop,["All companies";companies],'All companies');
        syncDropdown(ovFromYear,string(years),string(min(years)));
        syncDropdown(ovToYear,string(years),string(max(years)));

        syncDropdown(companyDrop,["All companies";companies],'All companies');
        syncDropdown(companyFilter,["All companies";companies],'All companies');
        syncDropdown(metricFilter,["All metrics";metrics],'All metrics');
        syncDropdown(yearFilter,["All years";string(years)],'All years');
        syncDropdown(sectionFilter,["All statements";tables],'All statements');

        datasetName.Text = activeFileName;
        datasetStats.Text = sprintf('%d rows | %d companies | %d metrics | FY %d–%d', ...
            height(T),numel(companies),numel(metrics),min(years),max(years));

        schemaTable.Data = buildSchemaHealth(T);
        updateDatasetPreview(string(dataSearchField.Value));
        updateCoverageChart();
        isSyncingControls = false;

        updateOverviewChart();
        selectPipelineStage(activePipelineStage);
    end

    function syncDropdown(dd,items,fallbackVal)
        oldVal = string(dd.Value);
        dd.Items = cellstr(items);
        if any(items == oldVal)
            dd.Value = char(oldVal);
        elseif any(items == string(fallbackVal))
            dd.Value = char(string(fallbackVal));
        else
            dd.Value = char(items(1));
        end
    end

    function presetOverview(compVal,chartMode)
        if any(string(ovCompanyDrop.Items) == string(compVal))
            ovCompanyDrop.Value = char(string(compVal));
        end
        ovChartType.Value = char(string(chartMode));
        setActivePage(1);
        updateOverviewChart();
    end

    function updateOverviewChart()
        if isSyncingControls, return; end
        metric = string(ovMetricDrop.Value);
        comp = string(ovCompanyDrop.Value);
        y1 = str2double(ovFromYear.Value);
        y2 = str2double(ovToYear.Value);
        if y1 > y2
            tmp = y1; y1 = y2; y2 = tmp;
            ovFromYear.Value = char(string(y1));
            ovToYear.Value = char(string(y2));
        end
        mode = string(ovChartType.Value);
        showLbl = logical(ovShowLabels.Value);

        M = T(T.Metric == metric & T.FiscalYear >= y1 & T.FiscalYear <= y2,:);
        if comp ~= "All companies"
            M = M(M.Company == comp,:);
        end

        cla(ax);
        try legend(ax,'off'); catch, end
        styleAxes(ax);
        ax.XGrid = 'on'; ax.YGrid = 'on';

        if isempty(M)
            title(ax,'No records match selected filters','Color',C_MUTED,'FontWeight','normal');
            ovInsightLabel.Text = 'Empty state — widen the year range or reset company.';
            return;
        end

        unitStr = char(M.Unit(1));
        coList = unique(M.Company,'stable');
        yrList = unique(M.FiscalYear,'sorted');

        hold(ax,'on');
        if mode == "Grouped Bar"
            if numel(yrList) == 1
                vals = nan(numel(coList),1);
                for ii = 1:numel(coList)
                    ix = M.Company == coList(ii) & M.FiscalYear == yrList(1);
                    if any(ix), vals(ii) = M.Value(find(ix,1,'first')); end
                end
                b = bar(ax,categorical(coList,coList),vals,'FaceColor',C_ACCENT,'EdgeColor','none');
                safeSetDataTips(b,unitStr);
                if showLbl
                    for ii = 1:numel(vals)
                        if isfinite(vals(ii))
                            text(ax,ii,vals(ii),fmt(vals(ii)), ...
                                'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                                'FontName',FONT_MONO,'FontSize',8,'Color',C_TEXT);
                        end
                    end
                end
                ylabel(ax,sprintf('%s (%s)',metric,unitStr),'Color',C_MUTED);
                title(ax,sprintf('%s — FY %d',metric,yrList(1)),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
            else
                Y = nan(numel(yrList),numel(coList));
                for ii = 1:numel(coList)
                    for jj = 1:numel(yrList)
                        ix = M.Company == coList(ii) & M.FiscalYear == yrList(jj);
                        if any(ix), Y(jj,ii) = M.Value(find(ix,1,'first')); end
                    end
                end
                b = bar(ax,yrList,Y,'grouped','EdgeColor','none');
                for ii = 1:numel(b)
                    b(ii).FaceColor = C_SERIES(mod(ii-1,size(C_SERIES,1))+1,:);
                    b(ii).DisplayName = char(coList(ii));
                    safeSetDataTips(b(ii),unitStr);
                    if showLbl && numel(yrList)*numel(coList) <= 28
                        try
                            xp = b(ii).XEndPoints;
                            yp = b(ii).YEndPoints;
                            for kk = 1:numel(xp)
                                if isfinite(yp(kk))
                                    text(ax,xp(kk),yp(kk),sprintf('%.0f',yp(kk)), ...
                                        'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                                        'FontName',FONT_MONO,'FontSize',7,'Color',C_MUTED);
                                end
                            end
                        catch
                        end
                    end
                end
                xticks(ax,yrList);
                xlabel(ax,'Fiscal Year','Color',C_MUTED);
                ylabel(ax,sprintf('%s (%s)',metric,unitStr),'Color',C_MUTED);
                title(ax,sprintf('%s (%d–%d)',metric,y1,y2),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
                styleLegend(ax);
            end
        else
            yLabelTxt = sprintf('%s (%s)',metric,unitStr);
            titleTxt = sprintf('%s (%d–%d)',metric,y1,y2);
            tipUnit = unitStr;
            if mode == "YoY % Growth"
                yLabelTxt = 'YoY %';
                titleTxt = sprintf('%s YoY %% (%d–%d)',metric,y1,y2);
                tipUnit = '%';
            elseif mode == "Indexed = 100"
                yLabelTxt = sprintf('Index (%d=100)',y1);
                titleTxt = sprintf('%s indexed (%d=100)',metric,y1);
                tipUnit = 'index';
            end

            plottedAny = false;
            for ii = 1:numel(coList)
                S = sortrows(M(M.Company == coList(ii),:),'FiscalYear');
                if isempty(S), continue; end
                xVals = S.FiscalYear;
                yVals = S.Value;
                if mode == "YoY % Growth"
                    if numel(xVals) < 2, continue; end
                    prev = yVals(1:end-1);
                    nextVals = yVals(2:end);
                    yPlot = nan(size(prev));
                    valid = prev ~= 0;
                    yPlot(valid) = 100 * (nextVals(valid) - prev(valid)) ./ prev(valid);
                    xPlot = xVals(2:end);
                elseif mode == "Indexed = 100"
                    if yVals(1) == 0, continue; end
                    xPlot = xVals;
                    yPlot = 100 * yVals / yVals(1);
                else
                    xPlot = xVals;
                    yPlot = yVals;
                end
                col = C_SERIES(mod(ii-1,size(C_SERIES,1))+1,:);
                ls = LINE_STYLES{mod(ii-1,numel(LINE_STYLES))+1};
                mk = MARKERS{mod(ii-1,numel(MARKERS))+1};
                h = plot(ax,xPlot,yPlot,[ls mk],'LineWidth',1.8,'MarkerSize',6, ...
                    'Color',col,'MarkerFaceColor',col,'MarkerEdgeColor',C_SURF, ...
                    'DisplayName',char(coList(ii)));
                safeSetDataTips(h,tipUnit);
                plottedAny = true;
                if showLbl && numel(xPlot)*numel(coList) <= 32
                    for kk = 1:numel(xPlot)
                        if isfinite(yPlot(kk))
                            if mode == "YoY % Growth"
                                txtLbl = [fmtSigned(yPlot(kk)) '%'];
                            elseif mode == "Indexed = 100"
                                txtLbl = sprintf('%.1f',yPlot(kk));
                            else
                                txtLbl = fmt(yPlot(kk));
                            end
                            text(ax,xPlot(kk),yPlot(kk),['  ' txtLbl], ...
                                'FontName',FONT_MONO,'FontSize',7,'Color',col,'VerticalAlignment','bottom');
                        end
                    end
                end
            end
            if mode == "YoY % Growth" && ~plottedAny
                title(ax,'Select at least 2 years for YoY %','Color',C_MUTED,'FontWeight','normal');
            else
                if numel(yrList) >= 1, xticks(ax,yrList); end
                if mode == "YoY % Growth"
                    yline(ax,0,'--','Color',C_BORDER,'HandleVisibility','off');
                elseif mode == "Indexed = 100"
                    yline(ax,100,'--','Color',C_BORDER,'HandleVisibility','off');
                end
                xlabel(ax,'Fiscal Year','Color',C_MUTED);
                ylabel(ax,yLabelTxt,'Color',C_MUTED);
                title(ax,titleTxt,'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
                if plottedAny, styleLegend(ax); end
            end
        end
        hold(ax,'off');
        grid(ax,'on');

        [hiVal,hiIdx] = max(M.Value);
        [loVal,loIdx] = min(M.Value);
        ovInsightLabel.Text = sprintf( ...
            '%d rows | Peak %s (%s, %d) | Low %s (%s, %d)', ...
            height(M),fmt(hiVal),char(M.Company(hiIdx)),M.FiscalYear(hiIdx), ...
            fmt(loVal),char(M.Company(loIdx)),M.FiscalYear(loIdx));
    end

    function askCurrentOverview(~,~)
        metric = string(ovMetricDrop.Value);
        comp = string(ovCompanyDrop.Value);
        y1 = str2double(ovFromYear.Value);
        y2 = str2double(ovToYear.Value);
        mode = string(ovChartType.Value);
        if y1 == y2
            if comp == "All companies"
                q = sprintf('What was %s in %d?',lower(metric),y1);
            else
                q = sprintf('What was %s for %s in %d?',lower(metric),comp,y1);
            end
        elseif mode == "YoY % Growth" || mode == "Indexed = 100"
            if comp == "All companies"
                q = sprintf('What was %s growth from %d to %d?',lower(metric),y1,y2);
            else
                q = sprintf('What was %s growth for %s from %d to %d?',lower(metric),comp,y1,y2);
            end
        elseif mode == "Grouped Bar"
            if comp == "All companies"
                q = sprintf('Compare %s in %d and %d',lower(metric),y1,y2);
            else
                q = sprintf('Compare %s for %s in %d and %d',lower(metric),comp,y1,y2);
            end
        else
            if comp == "All companies"
                q = sprintf('Show %s trend from %d to %d',lower(metric),y1,y2);
            else
                q = sprintf('Show %s trend for %s from %d to %d',lower(metric),comp,y1,y2);
            end
        end
        jumpToAsk(q,comp,true);
    end

    function selectPipelineStage(stageIdx)
        activePipelineStage = stageIdx;
        for ii = 1:5
            if ii == stageIdx
                stageBtns(ii).BackgroundColor = C_SURF;
                stageBtns(ii).FontColor = C_ACCENT;
                stageBtns(ii).FontWeight = 'bold';
            else
                stageBtns(ii).BackgroundColor = C_BG;
                stageBtns(ii).FontColor = C_MUTED;
                stageBtns(ii).FontWeight = 'normal';
            end
        end
        switch stageIdx
            case 1
                stageDetailArea.Value = { ...
                    'ACTIVE'; ...
                    'Cell-level table storing company, fiscal year, statement, row, column, page, and cell coordinates.'; ...
                    ''; ...
                    sprintf('Rows: %d | Companies: %d',height(T),numel(unique(T.Company))); ...
                    'Future: LayoutLMv3 PDF table extraction.'};
                stageActionBtn.Text = 'Open Data';
            case 2
                stageDetailArea.Value = { ...
                    'ACTIVE'; ...
                    'Extracts metric (longest match + aliases), company, fiscal years, and intent.'; ...
                    ''; ...
                    sprintf('Last metric: %s',nonEmpty(lastQueryInfo.metric,'None')); ...
                    sprintf('Last intent: %s',nonEmpty(lastQueryInfo.intent,'None'))};
                stageActionBtn.Text = 'Open Ask';
            case 3
                stageDetailArea.Value = { ...
                    'ACTIVE'; ...
                    'Lexical token-overlap ranker applied after exact metric, company, and year filtering.'; ...
                    ''; ...
                    sprintf('Last rows: %d | Top score: %d',lastQueryInfo.rowsRetrieved,lastQueryInfo.topScore); ...
                    'Future: BM25 / ColBERT retrieval.'};
                stageActionBtn.Text = 'Open Evidence';
            case 4
                stageDetailArea.Value = { ...
                    'ACTIVE'; ...
                    'All deltas, % changes, and CAGRs computed deterministically in MATLAB arithmetic.'};
                stageActionBtn.Text = 'View trace';
            case 5
                stageDetailArea.Value = { ...
                    'ACTIVE'; ...
                    'Verifies Company, Metric, FiscalYear, TableTitle, Page, and Cell fields before PASS.'; ...
                    ''; ...
                    sprintf('Last status: %s',lastQueryInfo.status); ...
                    'Future: LLM synthesis with citation guardrails.'};
                stageActionBtn.Text = 'View citations';
        end
    end

    function openStageTab(~,~)
        switch activePipelineStage
            case 1, setActivePage(4);
            case 2, setActivePage(2);
            case 3, setActivePage(3);
            case {4,5}
                setActivePage(2);
                setSubTab(leftTabBtns,leftTabLines,leftSubPanels,1);
        end
    end

    % =====================================================================
    % ASK VIEW CALLBACKS
    % =====================================================================
    function previewQuestionLive(~,event)
        updateParsePills(string(event.Value));
    end

    function questionSubmitted(~,~)
        if strlength(strtrim(string(questionField.Value))) > 0
            askQuestion();
        end
    end

    function companyChanged(~,~)
        updateParsePills(string(questionField.Value));
    end

    function updateParsePills(q)
        if strlength(strtrim(q)) == 0
            setPill(pillCompany,sprintf('Company: %s',char(companyDrop.Value)),false);
            setPill(pillMetric,'Metric: —',false);
            setPill(pillYears,'Years: Auto',false);
            setPill(pillIntent,'Intent: —',false);
            return;
        end
        [metric,years,intent,comp] = parseQuery(q,T);
        if string(companyDrop.Value) ~= "All companies"
            comp = string(companyDrop.Value);
        end
        if comp == ""
            setPill(pillCompany,'Company: All',false);
        else
            setPill(pillCompany,sprintf('Company: %s',char(comp)),true);
        end
        if metric == ""
            setPill(pillMetric,'Metric: Unknown',false);
        else
            setPill(pillMetric,sprintf('Metric: %s',char(metric)),true);
        end
        if isempty(years)
            setPill(pillYears,'Years: Auto',false);
        else
            setPill(pillYears,['Years: ' char(strjoin(string(sort(years)),'–'))],true);
        end
        setPill(pillIntent,sprintf('Intent: %s',upper(char(intent))),true);
    end

    function setPill(lbl,txt,isMatched)
        lbl.Text = char(txt);
        lbl.BackgroundColor = C_BG;
        if isMatched
            lbl.FontColor = C_ACCENT;
        else
            lbl.FontColor = C_MUTED;
        end
    end

    function runSelectedSample(~,~)
        idx = find(sampleLabels == string(sampleDrop.Value),1,'first');
        if isempty(idx) || idx > height(sampleTbl), return; end
        q = string(sampleTbl.Question(idx));
        comp = string(sampleTbl.Company(idx));
        if ~any(string(companyDrop.Items) == comp)
            comp = "All companies";
        end
        runSampleQuery(q,comp);
    end

    function runSampleQuery(q,comp)
        questionField.Value = char(q);
        if any(string(companyDrop.Items) == string(comp))
            companyDrop.Value = char(string(comp));
        else
            companyDrop.Value = 'All companies';
        end
        updateParsePills(q);
        askQuestion();
    end

    function askQuestion(~,~)
        q = strtrim(string(questionField.Value));
        if strlength(q) == 0
            setBadgeState(verifyBadge,'EMPTY',false);
            ansMetaLabel.Text = 'Enter a question or click a sample above.';
            return;
        end

        % Brief loading state
        setBadgeState(verifyBadge,'LOADING',true);
        ansMetaLabel.Text = 'Retrieving and verifying evidence...';
        drawnow;

        updateParsePills(q);
        [metric,years,intent,comp] = parseQuery(q,T);
        if string(companyDrop.Value) ~= "All companies"
            comp = string(companyDrop.Value);
        end

        if metric == ""
            answerArea.Value = { ...
                'Metric not recognized in question.'; ...
                ['Supported: ' char(strjoin(unique(T.Metric,'stable'),', ')) '.']};
            calcArea.Value = {'CALCULATION TRACE';'Skipped — no metric matched.'};
            citeArea.Value = {'CITATIONS';'ABSTAINED — metric not found.'};
            setBadgeState(verifyBadge,'ABSTAINED',false);
            ansMetaLabel.Text = 'Error state — clarify metric name and retry.';
            resultTable.Data = T([],:);
            currentResults = T([],:);
            resultDetailLbl.Text = 'No rows retrieved.';
            inspectResultBtn.Enable = 'off';
            exportResultsBtn.Enable = 'off';
            askCopyBtn.Enable = 'off';
            cla(askAx); try legend(askAx,'off'); catch, end
            styleAxes(askAx);
            title(askAx,'No evidence to plot','Color',C_MUTED,'FontWeight','normal');
            statusArea.Value = {'STATUS: ABSTAINED (unrecognized metric)'; sprintf('Query: %s',char(q))};
            lastQueryInfo = struct('metric',"",'company',comp,'years',years,'intent',intent, ...
                'rowsRetrieved',0,'status',"ABSTAINED",'topScore',0);
            recordHistory(q,comp,"ABSTAIN");
            return;
        end

        C = T(T.Metric == metric,:);
        if comp ~= "" && comp ~= "All companies"
            C = C(C.Company == comp,:);
        end
        if ~isempty(years)
            if intent == "trend" && numel(years) >= 2
                C = C(C.FiscalYear >= min(years) & C.FiscalYear <= max(years),:);
            else
                C = C(ismember(C.FiscalYear,years),:);
            end
        end

        if isempty(C)
            answerArea.Value = {'Insufficient evidence for the requested company, metric, and period.'};
            calcArea.Value = {'CALCULATION TRACE';'Skipped — empty evidence set.'};
            citeArea.Value = {'CITATIONS';'FAIL — no matching source row.'};
            setBadgeState(verifyBadge,'NO DATA',false);
            ansMetaLabel.Text = 'Empty state — adjust company or year.';
            resultTable.Data = C;
            currentResults = C;
            resultDetailLbl.Text = 'No matching rows.';
            inspectResultBtn.Enable = 'off';
            exportResultsBtn.Enable = 'off';
            askCopyBtn.Enable = 'off';
            cla(askAx); try legend(askAx,'off'); catch, end
            styleAxes(askAx);
            title(askAx,'No matching records','Color',C_MUTED,'FontWeight','normal');
            statusArea.Value = {'STATUS: NO DATA'; sprintf('Metric: %s | Company: %s',char(metric),char(nonEmpty(comp,'All')))};
            lastQueryInfo = struct('metric',metric,'company',comp,'years',years,'intent',intent, ...
                'rowsRetrieved',0,'status',"NO DATA",'topScore',0);
            recordHistory(q,nonEmpty(comp,"All"),"NO DATA");
            return;
        end

        C.Score = scoreRows(C,q);
        C = sortrows(C,{'Score','FiscalYear','Company'},{'descend','ascend','ascend'});
        topScore = max(C.Score);

        displayCols = {'Score','Company','FiscalYear','Metric','Value','Unit','Page','Cell','TableTitle','RowLabel','ColumnHeader'};
        keepCols = displayCols(ismember(displayCols,C.Properties.VariableNames));
        resultTable.Data = C(:,keepCols);
        currentResults = C;
        exportResultsBtn.Enable = 'on';
        inspectResultBtn.Enable = 'on';
        askCopyBtn.Enable = 'on';
        resultDetailLbl.Text = sprintf('%d rows retrieved (top score %d). Select a row for coordinates.',height(C),topScore);

        [aLines,cLines,vLines,bText,bKind,plotMeta] = answerFromEvidence(C,metric,years,intent);
        if isfield(plotMeta,'mode') && plotMeta.mode == "single_context"
            ctx = sortrows(T(T.Company == plotMeta.company & T.Metric == metric,:),'FiscalYear');
            if ~isempty(ctx)
                plotMeta.yrs = ctx.FiscalYear;
                plotMeta.vals = ctx.Value;
            end
        end
        answerArea.Value = aLines;
        calcArea.Value = cLines;
        citeArea.Value = vLines;
        setBadgeState(verifyBadge,bText,bKind == "pass" || bKind == "multi");

        ansMetaLabel.Text = sprintf('%s  |  %s  |  %d rows', ...
            char(metric),char(nonEmpty(comp,'All companies')),height(C));
        plotAskChart(plotMeta);

        statusArea.Value = { ...
            sprintf('STATUS: %s | ROWS: %d | TOP SCORE: %d',bText,height(C),topScore); ...
            sprintf('Metric: %s | Company: %s | Years: %s | Intent: %s', ...
                char(metric),char(nonEmpty(comp,'All')), ...
                char(nonEmpty(strjoin(string(sort(years)),','),'Auto')),char(intent))};

        lastQueryInfo = struct('metric',metric,'company',nonEmpty(comp,"All companies"), ...
            'years',years,'intent',intent,'rowsRetrieved',height(C),'status',string(bText),'topScore',topScore);
        recordHistory(q,nonEmpty(comp,"All companies"),string(bText));
        selectPipelineStage(activePipelineStage);
        setActivePage(2);
    end

    function plotAskChart(meta)
        cla(askAx);
        try legend(askAx,'off'); catch, end
        styleAxes(askAx);
        askAx.XGrid = 'on'; askAx.YGrid = 'on';
        if isempty(meta) || ~isfield(meta,'mode') || meta.mode == "none"
            title(askAx,'No chart for this response','Color',C_MUTED,'FontWeight','normal');
            return;
        end
        hold(askAx,'on');
        switch meta.mode
            case "pair_bar"
                xCats = categorical({sprintf('FY %d',meta.y1),sprintf('FY %d',meta.y2)}, ...
                    {sprintf('FY %d',meta.y1),sprintf('FY %d',meta.y2)});
                b = bar(askAx,xCats,[meta.v1 meta.v2],'BarWidth',0.48,'EdgeColor','none');
                b.FaceColor = 'flat';
                b.CData = [C_SERIES(3,:); C_ACCENT];
                safeSetDataTips(b,meta.unit);
                text(askAx,1,meta.v1,fmt(meta.v1),'HorizontalAlignment','center', ...
                    'VerticalAlignment','bottom','FontName',FONT_MONO,'FontSize',8,'Color',C_MUTED);
                text(askAx,2,meta.v2,sprintf('%s (%s%%)',fmt(meta.v2),fmtSigned(meta.pct)), ...
                    'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                    'FontName',FONT_MONO,'FontSize',8,'FontWeight','bold','Color',C_TEXT);
                ylabel(askAx,meta.unit,'Color',C_MUTED);
                title(askAx,sprintf('%s — %s',meta.company,meta.metric),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);

            case "multi_pair_bar"
                cats = categorical(meta.companies,meta.companies);
                Y = [meta.v1(:) meta.v2(:)];
                b = bar(askAx,cats,Y,'grouped','EdgeColor','none');
                b(1).FaceColor = C_SERIES(3,:); b(1).DisplayName = sprintf('FY %d',meta.y1);
                b(2).FaceColor = C_ACCENT;      b(2).DisplayName = sprintf('FY %d',meta.y2);
                safeSetDataTips(b(1),meta.unit);
                safeSetDataTips(b(2),meta.unit);
                ylabel(askAx,meta.unit,'Color',C_MUTED);
                title(askAx,sprintf('%s (%d vs %d)',meta.metric,meta.y1,meta.y2),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
                styleLegend(askAx);

            case "company_bar"
                cats = categorical(meta.companies,meta.companies);
                b = bar(askAx,cats,meta.values,'FaceColor',C_ACCENT,'EdgeColor','none');
                safeSetDataTips(b,meta.unit);
                for ii = 1:numel(meta.values)
                    text(askAx,ii,meta.values(ii),fmt(meta.values(ii)), ...
                        'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                        'FontName',FONT_MONO,'FontSize',8,'Color',C_TEXT);
                end
                ylabel(askAx,meta.unit,'Color',C_MUTED);
                title(askAx,sprintf('%s — FY %d',meta.metric,meta.year),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);

            case "trend_line"
                for ii = 1:numel(meta.companies)
                    col = C_SERIES(mod(ii-1,size(C_SERIES,1))+1,:);
                    ls = LINE_STYLES{mod(ii-1,numel(LINE_STYLES))+1};
                    mk = MARKERS{mod(ii-1,numel(MARKERS))+1};
                    h = plot(askAx,meta.series{ii}.yrs,meta.series{ii}.vals,[ls mk], ...
                        'LineWidth',1.8,'MarkerSize',5,'Color',col,'MarkerFaceColor',col, ...
                        'MarkerEdgeColor',C_SURF,'DisplayName',char(meta.companies(ii)));
                    safeSetDataTips(h,meta.unit);
                end
                if isfield(meta,'allYears') && ~isempty(meta.allYears)
                    xticks(askAx,meta.allYears);
                end
                xlabel(askAx,'Fiscal Year','Color',C_MUTED);
                ylabel(askAx,meta.unit,'Color',C_MUTED);
                title(askAx,sprintf('%s trajectory',meta.metric),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
                styleLegend(askAx);

            case "single_context"
                h = plot(askAx,meta.yrs,meta.vals,'-o','LineWidth',1.6,'Color',C_MUTED, ...
                    'MarkerFaceColor',C_MUTED,'MarkerEdgeColor',C_SURF,'DisplayName',char(meta.metric));
                safeSetDataTips(h,meta.unit);
                plot(askAx,meta.highlightYr,meta.highlightVal,'o','MarkerSize',9, ...
                    'MarkerFaceColor',C_ACCENT,'MarkerEdgeColor',C_TEXT,'LineWidth',1, ...
                    'DisplayName',sprintf('FY %d',meta.highlightYr));
                text(askAx,meta.highlightYr,meta.highlightVal,['  ' fmt(meta.highlightVal)], ...
                    'FontName',FONT_MONO,'FontSize',8,'FontWeight','bold','Color',C_TEXT,'VerticalAlignment','bottom');
                xticks(askAx,meta.yrs);
                ylabel(askAx,meta.unit,'Color',C_MUTED);
                title(askAx,sprintf('%s — %s (FY %d)',meta.company,meta.metric,meta.highlightYr),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
                styleLegend(askAx);
        end
        hold(askAx,'off');
    end

    function recordHistory(q,comp,statusTxt)
        stamp = char(datetime('now','Format','HH:mm:ss'));
        lbl = sprintf('%s  %s  %s — %s',stamp,char(statusTxt),char(comp),char(q));
        historyLabels = [string(lbl); historyLabels];
        historyQueries = [string(q); historyQueries];
        historyCompanies = [string(comp); historyCompanies];
        if numel(historyLabels) > 25
            historyLabels = historyLabels(1:25);
            historyQueries = historyQueries(1:25);
            historyCompanies = historyCompanies(1:25);
        end
        historyList.Items = cellstr(historyLabels);
        rightTabBtns(2).Text = sprintf('History (%d)',numel(historyLabels));
    end

    function replayHistoryItem(~,~)
        val = string(historyList.Value);
        idx = find(historyLabels == val,1,'first');
        if isempty(idx), return; end
        runSampleQuery(historyQueries(idx),historyCompanies(idx));
    end

    function clearHistory(~,~)
        historyLabels = string.empty(0,1);
        historyQueries = string.empty(0,1);
        historyCompanies = string.empty(0,1);
        historyList.Items = {};
        rightTabBtns(2).Text = 'History (0)';
    end

    function selectResultRow(~,event)
        if isempty(event.Indices) || isempty(currentResults), return; end
        r = event.Indices(1,1);
        row = getDisplayedRow(resultTable,currentResults,r);
        if ~isempty(row)
            resultDetailLbl.Text = sprintf( ...
                '%s | %s | FY %d = %s %s | p.%d %s', ...
                char(row.Company),char(row.Metric),row.FiscalYear,fmt(row.Value),char(row.Unit), ...
                row.Page,char(row.Cell));
            selectedEvidenceRow = row;
            inspectResultBtn.Enable = 'on';
        end
    end

    function inspectSelectedResult(~,~)
        if isempty(currentResults), return; end
        row = selectedEvidenceRow;
        if isempty(row) || ~istable(row) || height(row) == 0
            row = currentResults(1,:);
        end
        jumpToExplorer(string(row.Company),string(row.Metric),string(row.FiscalYear));
        populateInspector(row);
    end

    function exportRetrievedEvidence(~,~)
        if isempty(currentResults)
            uialert(fig,'No retrieved evidence to export.','Nothing to export');
            return;
        end
        saveTableToCSV(currentResults,'finsight_retrieved_evidence.csv');
    end

    function copyCurrentAnswer(~,~)
        txt = strjoin(string(answerArea.Value),newline);
        try
            clipboard('copy',char(txt));
            ansMetaLabel.Text = 'Copied to clipboard.';
        catch
            ansMetaLabel.Text = 'Clipboard unavailable.';
        end
    end

    function clearAnswer(~,~)
        questionField.Value = '';
        updateParsePills("");
        answerArea.Value = {'Grounded answers appear here with verified values and source coordinates.'};
        calcArea.Value = {'CALCULATION TRACE';'No calculation yet.'};
        citeArea.Value = {'CITATIONS';'No citations yet.'};
        setBadgeState(verifyBadge,'READY',false);
        ansMetaLabel.Text = 'Enter a question or select a sample.';
        resultTable.Data = table();
        currentResults = T([],:);
        resultDetailLbl.Text = 'No rows retrieved yet.';
        inspectResultBtn.Enable = 'off';
        exportResultsBtn.Enable = 'off';
        askCopyBtn.Enable = 'off';
        cla(askAx); try legend(askAx,'off'); catch, end
        styleAxes(askAx);
        title(askAx,'Run a query to plot evidence','Color',C_MUTED,'FontWeight','normal');
        statusArea.Value = {'Ready.'};
    end

    function jumpToAsk(q,comp,autoRun)
        if any(string(companyDrop.Items) == string(comp))
            companyDrop.Value = char(string(comp));
        else
            companyDrop.Value = 'All companies';
        end
        if strlength(string(q)) > 0
            questionField.Value = char(string(q));
        end
        updateParsePills(string(questionField.Value));
        setActivePage(2);
        if autoRun && strlength(strtrim(string(q))) > 0
            askQuestion();
        end
    end

    % =====================================================================
    % EVIDENCE EXPLORER CALLBACKS
    % =====================================================================
    function jumpToExplorer(comp,metric,yr)
        isSyncingControls = true;
        if any(string(companyFilter.Items) == string(comp))
            companyFilter.Value = char(string(comp));
        end
        if any(string(metricFilter.Items) == string(metric))
            metricFilter.Value = char(string(metric));
        end
        if any(string(yearFilter.Items) == string(yr))
            yearFilter.Value = char(string(yr));
        end
        sectionFilter.Value = 'All statements';
        searchFilter.Value = '';
        isSyncingControls = false;
        applyEvidenceFilter();
        setActivePage(3);
    end

    function liveSearchEvidence(~,event)
        applyEvidenceFilter(string(event.Value));
    end

    function resetEvidenceFilters(~,~)
        isSyncingControls = true;
        companyFilter.Value = 'All companies';
        metricFilter.Value = 'All metrics';
        yearFilter.Value = 'All years';
        sectionFilter.Value = 'All statements';
        searchFilter.Value = '';
        isSyncingControls = false;
        applyEvidenceFilter("");
    end

    function applyEvidenceFilter(termOverride)
        if isSyncingControls, return; end
        if nargin < 1
            term = lower(strtrim(string(searchFilter.Value)));
        else
            term = lower(strtrim(string(termOverride)));
        end
        F = T;
        if string(companyFilter.Value) ~= "All companies"
            F = F(F.Company == string(companyFilter.Value),:);
        end
        if string(metricFilter.Value) ~= "All metrics"
            F = F(F.Metric == string(metricFilter.Value),:);
        end
        if string(yearFilter.Value) ~= "All years"
            F = F(F.FiscalYear == str2double(yearFilter.Value),:);
        end
        if string(sectionFilter.Value) ~= "All statements"
            F = F(F.TableTitle == string(sectionFilter.Value),:);
        end
        if strlength(term) > 0
            mask = contains(lower(F.Company),term) | ...
                   contains(lower(F.Section),term) | ...
                   contains(lower(F.TableTitle),term) | ...
                   contains(lower(F.Metric),term) | ...
                   contains(lower(F.RowLabel),term) | ...
                   contains(lower(F.ColumnHeader),term) | ...
                   contains(lower(F.Cell),term);
            F = F(mask,:);
        end
        filteredEvidence = F;
        evidenceTable.Data = F;
        evidenceTable.ColumnName = F.Properties.VariableNames;

        if isempty(F)
            evSummaryLbl.Text = '  0 records — click Reset to clear filters.';
        else
            uMetrics = unique(F.Metric,'stable');
            uComps = unique(F.Company,'stable');
            if numel(uMetrics) == 1
                unitStr = char(F.Unit(1));
                evSummaryLbl.Text = sprintf( ...
                    '  %d rows | %s | min %s | avg %s | max %s | sum %s %s', ...
                    height(F),char(uMetrics(1)), ...
                    fmt(min(F.Value)),fmt(mean(F.Value)),fmt(max(F.Value)),fmt(sum(F.Value)),unitStr);
            else
                evSummaryLbl.Text = sprintf( ...
                    '  %d / %d rows | %d companies | %d metrics | FY %d–%d', ...
                    height(F),height(T),numel(uComps),numel(uMetrics),min(F.FiscalYear),max(F.FiscalYear));
            end
        end
    end

    function selectEvidence(~,event)
        if isempty(event.Indices), return; end
        r = event.Indices(1,1);
        row = getDisplayedRow(evidenceTable,filteredEvidence,r);
        if ~isempty(row)
            populateInspector(row);
        end
    end

    function populateInspector(row)
        selectedEvidenceRow = row;
        inspAskBtn.Enable = 'on';
        inspOverviewBtn.Enable = 'on';

        inspMetaArea.Value = { ...
            sprintf('%s | %s | FY %d',char(row.Company),char(row.Metric),row.FiscalYear); ...
            sprintf('Value:  %s %s (%s)',fmt(row.Value),char(row.Unit),char(row.Currency)); ...
            sprintf('Table:  %s | p.%d',char(row.TableTitle),row.Page); ...
            sprintf('Cell:   %s | %s / %s',char(row.Cell),char(row.RowLabel),char(row.ColumnHeader)); ...
            sprintf('Origin: %s',char(row.DataOrigin))};

        sub = T(T.Company == row.Company & T.TableTitle == row.TableTitle,:);
        yrs = unique(sub.FiscalYear,'sorted');
        mets = unique(sub.RowLabel,'stable');
        gridData = cell(numel(mets),numel(yrs)+1);
        hiRow = 0; hiCol = 0;
        for mi = 1:numel(mets)
            gridData{mi,1} = char(mets(mi));
            for yi = 1:numel(yrs)
                ix = sub.RowLabel == mets(mi) & sub.FiscalYear == yrs(yi);
                if any(ix)
                    idx1 = find(ix,1,'first');
                    gridData{mi,yi+1} = fmt(sub.Value(idx1));
                    if mets(mi) == row.RowLabel && yrs(yi) == row.FiscalYear
                        hiRow = mi; hiCol = yi + 1;
                    end
                else
                    gridData{mi,yi+1} = '—';
                end
            end
        end
        colNames = ['RowLabel'; cellstr("FY_" + string(yrs))];
        coordTable.Data = cell2table(gridData,'VariableNames',matlab.lang.makeValidName(colNames));
        coordTable.ColumnName = ['Metric'; cellstr("FY " + string(yrs))];
        try
            removeStyle(coordTable);
            if hiRow > 0 && hiCol > 0
                if isempty(inspectorStyle)
                    inspectorStyle = uistyle('BackgroundColor',C_ACCENT,'FontColor',C_BG,'FontWeight','bold');
                end
                addStyle(coordTable,inspectorStyle,'cell',[hiRow hiCol]);
            end
        catch
        end

        S = sortrows(T(T.Company == row.Company & T.Metric == row.Metric,:),'FiscalYear');
        cla(inspAx);
        styleAxes(inspAx);
        inspAx.XGrid = 'on'; inspAx.YGrid = 'on';
        if ~isempty(S)
            hold(inspAx,'on');
            h = plot(inspAx,S.FiscalYear,S.Value,'-o','LineWidth',1.6,'Color',C_MUTED, ...
                'MarkerFaceColor',C_MUTED,'MarkerEdgeColor',C_SURF);
            safeSetDataTips(h,char(row.Unit));
            plot(inspAx,row.FiscalYear,row.Value,'o','MarkerSize',8, ...
                'MarkerFaceColor',C_ACCENT,'MarkerEdgeColor',C_TEXT,'LineWidth',1);
            text(inspAx,row.FiscalYear,row.Value,['  ' fmt(row.Value)], ...
                'FontName',FONT_MONO,'FontSize',8,'FontWeight','bold','Color',C_TEXT,'VerticalAlignment','bottom');
            xticks(inspAx,S.FiscalYear);
            ylabel(inspAx,char(row.Unit),'Color',C_MUTED);
            title(inspAx,sprintf('%s — %s',char(row.Company),char(row.Metric)),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
            hold(inspAx,'off');
        end
    end

    function askFromInspector(~,~)
        if isempty(selectedEvidenceRow) || height(selectedEvidenceRow) == 0, return; end
        r = selectedEvidenceRow(1,:);
        q = sprintf('What was %s growth for %s?',lower(char(r.Metric)),char(r.Company));
        jumpToAsk(q,string(r.Company),true);
    end

    function plotFromInspector(~,~)
        if isempty(selectedEvidenceRow) || height(selectedEvidenceRow) == 0, return; end
        r = selectedEvidenceRow(1,:);
        if any(string(ovMetricDrop.Items) == string(r.Metric))
            ovMetricDrop.Value = char(r.Metric);
        end
        if any(string(ovCompanyDrop.Items) == string(r.Company))
            ovCompanyDrop.Value = char(r.Company);
        end
        ovChartType.Value = 'Line Trend';
        updateOverviewChart();
        setActivePage(1);
    end

    function exportFilteredEvidence(~,~)
        if isempty(filteredEvidence)
            uialert(fig,'No filtered rows to export.','Nothing to export');
            return;
        end
        saveTableToCSV(filteredEvidence,'finsight_filtered_evidence.csv');
    end

    % =====================================================================
    % DATASET MANAGER CALLBACKS
    % =====================================================================
    function importDataset(~,~)
        [f,p] = uigetfile({'*.csv;*.xlsx;*.xls','Financial dataset (*.csv, *.xlsx, *.xls)'});
        figure(fig);
        if isequal(f,0), return; end
        try
            newT = readEvidence(fullfile(p,f));
            T = newT;
            activeFileName = f;
            currentResults = T([],:);
            selectedEvidenceRow = [];
            refreshDashboard();
            applyEvidenceFilter();
            uialert(fig,sprintf('Loaded %d rows from %s.',height(T),f),'Imported');
        catch ME
            uialert(fig,ME.message,'Import failed');
        end
    end

    function exportActiveDataset(~,~)
        saveTableToCSV(T,'finsight_active_dataset.csv');
    end

    function saveTemplateCSV(~,~)
        tmpl = table("Example Corp",2025,"Consolidated Statements of Operations", ...
            "Income Statement","Revenue","Revenue","FY 2025",1000.00, ...
            "USD millions","USD",42,"R1-C1","User imported", ...
            'VariableNames',{'Company','FiscalYear','Section','TableTitle','Metric', ...
            'RowLabel','ColumnHeader','Value','Unit','Currency','Page','Cell','DataOrigin'});
        saveTableToCSV(tmpl,'finsight_dataset_template.csv');
    end

    function resetToDemo(~,~)
        choice = uiconfirm(fig,'Reload bundled demonstration dataset?', ...
            'Reset demo data','Options',{'Reset','Cancel'},'DefaultOption',1,'CancelOption',2);
        if choice == "Cancel", return; end
        T = readEvidence(demoFile);
        activeFileName = 'financial_evidence_dataset.csv';
        currentResults = T([],:);
        selectedEvidenceRow = [];
        refreshDashboard();
        applyEvidenceFilter();
    end

    function updateCoverageChart()
        mode = string(covModeDrop.Value);
        cla(covAx);
        styleAxes(covAx);
        if mode == "Records by Company"
            covAx.XGrid = 'off'; covAx.YGrid = 'on';
            keys = unique(T.Company,'stable');
            counts = arrayfun(@(k) sum(T.Company == k),keys);
            cats = categorical(keys,keys);
            b = bar(covAx,cats,counts,'FaceColor',C_ACCENT,'EdgeColor','none');
            safeSetDataTips(b,'rows');
            for ii = 1:numel(counts)
                text(covAx,ii,counts(ii),num2str(counts(ii)), ...
                    'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                    'FontName',FONT_MONO,'FontSize',8,'Color',C_TEXT);
            end
            ylabel(covAx,'Rows','Color',C_MUTED);
        elseif mode == "Records by Statement"
            covAx.XGrid = 'on'; covAx.YGrid = 'off';
            keys = unique(T.TableTitle,'stable');
            counts = arrayfun(@(k) sum(T.TableTitle == k),keys);
            cats = categorical(keys,keys);
            b = barh(covAx,cats,counts,'FaceColor',C_ACCENT,'EdgeColor','none');
            safeSetDataTips(b,'rows');
            for ii = 1:numel(counts)
                text(covAx,counts(ii),ii,[' ' num2str(counts(ii))], ...
                    'HorizontalAlignment','left','VerticalAlignment','middle', ...
                    'FontName',FONT_MONO,'FontSize',8,'Color',C_TEXT);
            end
            xlabel(covAx,'Rows','Color',C_MUTED);
        else
            covAx.XGrid = 'off'; covAx.YGrid = 'on';
            keys = unique(T.FiscalYear,'sorted');
            counts = arrayfun(@(k) sum(T.FiscalYear == k),keys);
            cats = categorical(string(keys),string(keys));
            b = bar(covAx,cats,counts,'FaceColor',C_ACCENT,'EdgeColor','none');
            safeSetDataTips(b,'rows');
            for ii = 1:numel(counts)
                text(covAx,ii,counts(ii),num2str(counts(ii)), ...
                    'HorizontalAlignment','center','VerticalAlignment','bottom', ...
                    'FontName',FONT_MONO,'FontSize',8,'Color',C_TEXT);
            end
            ylabel(covAx,'Rows','Color',C_MUTED);
        end
        title(covAx,char(mode),'FontName',FONT_SANS,'FontWeight','bold','Color',C_TEXT);
    end

    function liveSearchDataset(~,event)
        updateDatasetPreview(string(event.Value));
    end

    function updateDatasetPreview(term)
        term = lower(strtrim(string(term)));
        P = T;
        if strlength(term) > 0
            mask = contains(lower(P.Company),term) | ...
                   contains(lower(P.Metric),term) | ...
                   contains(lower(P.TableTitle),term) | ...
                   contains(lower(P.Section),term) | ...
                   contains(lower(P.Cell),term);
            P = P(mask,:);
        end
        datasetTable.Data = P;
        datasetTable.ColumnName = P.Properties.VariableNames;
        dataPreviewCount.Text = sprintf('%d / %d rows',height(P),height(T));
    end

    function saveTableToCSV(tbl,defaultName)
        [f,p] = uiputfile({'*.csv','CSV file (*.csv)'},'Save CSV',defaultName);
        figure(fig);
        if isequal(f,0), return; end
        try
            outPath = fullfile(p,f);
            writetable(tbl,outPath);
            uialert(fig,sprintf('Saved %d rows to:\n%s',height(tbl),outPath),'Exported');
        catch ME
            uialert(fig,ME.message,'Export failed');
        end
    end
end

% =========================================================================
% PURE HELPER FUNCTIONS
% =========================================================================
function txt = detectOriginLabel(tbl)
    if ismember("DataOrigin",string(tbl.Properties.VariableNames))
        orig = lower(strjoin(unique(tbl.DataOrigin),' '));
        if contains(orig,"synthetic")
            txt = "DEMO DATA";
        elseif contains(orig,"finqa") || contains(orig,"benchmark")
            txt = "BENCHMARK";
        else
            txt = "IMPORTED";
        end
    else
        txt = "IMPORTED";
    end
end

function T = readEvidence(file)
    T = readtable(file,'TextType','string');
    required = ["Company","FiscalYear","Section","TableTitle","Metric","RowLabel", ...
        "ColumnHeader","Value","Unit","Currency","Page","Cell"];
    missing = setdiff(required,string(T.Properties.VariableNames));
    if ~isempty(missing)
        error('Missing required columns: %s',strjoin(missing,", "));
    end
    strCols = ["Company","Section","TableTitle","Metric","RowLabel","ColumnHeader","Unit","Currency","Cell"];
    for k = 1:numel(strCols)
        T.(strCols(k)) = string(T.(strCols(k)));
    end
    T.FiscalYear = double(T.FiscalYear);
    T.Value = double(T.Value);
    T.Page = double(T.Page);
    if any(isnan(T.Value))
        error('Value column must contain numeric values only.');
    end
    if any(isnan(T.FiscalYear))
        error('FiscalYear column must contain numeric years only.');
    end
    if ~ismember("DataOrigin",string(T.Properties.VariableNames))
        T.DataOrigin = repmat("User imported",height(T),1);
    else
        T.DataOrigin = string(T.DataOrigin);
    end
end

function S = loadSampleQuestions(appDir)
    samplePath = fullfile(appDir,'sample_questions.csv');
    if isfile(samplePath)
        try
            S = readtable(samplePath,'TextType','string');
            if all(ismember(["Company","Question"],string(S.Properties.VariableNames)))
                S.Company = string(S.Company);
                S.Question = string(S.Question);
                return;
            end
        catch
        end
    end
    S = table( ...
        ["Apex Technologies";"Apex Technologies";"Northstar Retail";"Crescent Energy"], ...
        ["What was the revenue in 2025?"; ...
         "What was the revenue growth from 2023 to 2025?"; ...
         "Compare net income in 2022 and 2025"; ...
         "What was the difference in total assets between 2023 and 2025?"], ...
        'VariableNames',{'Company','Question'});
end

function labels = buildSampleLabels(S)
    n = height(S);
    labels = strings(n,1);
    for ii = 1:n
        labels(ii) = sprintf('%s: %s',char(S.Company(ii)),char(S.Question(ii)));
    end
end

function H = buildSchemaHealth(T)
    required = ["Company","FiscalYear","Section","TableTitle","Metric","RowLabel", ...
        "ColumnHeader","Value","Unit","Currency","Page","Cell","DataOrigin"];
    n = numel(required);
    colName = strings(n,1);
    status = strings(n,1);
    dtype = strings(n,1);
    nonEmpty = zeros(n,1);
    uniqueCnt = zeros(n,1);
    for ii = 1:n
        cn = required(ii);
        colName(ii) = cn;
        if ismember(cn,string(T.Properties.VariableNames))
            v = T.(cn);
            dtype(ii) = string(class(v));
            if isnumeric(v)
                valid = isfinite(v);
            else
                valid = strlength(strtrim(string(v))) > 0;
            end
            nonEmpty(ii) = sum(valid);
            uniqueCnt(ii) = numel(unique(v(valid)));
            if nonEmpty(ii) == height(T)
                status(ii) = "OK";
            else
                status(ii) = sprintf("%d missing",height(T)-nonEmpty(ii));
            end
        else
            status(ii) = "Missing";
            dtype(ii) = "—";
        end
    end
    H = table(colName,status,dtype,nonEmpty,uniqueCnt, ...
        'VariableNames',{'Column','Status','Type','ValidRows','UniqueValues'});
end

function [metric,years,intent,company] = parseQuery(q,T)
    ql = lower(string(q));
    metric = "";
    metrics = unique(T.Metric,'stable');

    [~,ord] = sort(strlength(metrics),'descend');
    for i = 1:numel(ord)
        m = metrics(ord(i));
        if contains(ql,lower(m))
            metric = m;
            break;
        end
    end

    if metric == ""
        aliases = { ...
            {"operating cash flow","cash flow from operations","operating cash","cfo"}, ...
            {"research and development","r&d","research & development","research","development"}, ...
            {"operating expenses","operating cost","opex","expenses"}, ...
            {"total liabilities","liabilities"}, ...
            {"total assets","assets"}, ...
            {"net income","net profit","profit","earnings"}, ...
            {"revenue","sales","turnover"}, ...
            {"cash equivalents","cash"}};
        canonical = ["Operating Cash Flow","Research and Development","Operating Expenses", ...
            "Total Liabilities","Total Assets","Net Income","Revenue","Cash"];
        for i = 1:numel(aliases)
            if any(contains(ql,string(aliases{i}))) && any(metrics == canonical(i))
                metric = canonical(i);
                break;
            end
        end
    end

    yr = regexp(char(q),'(19|20)\d{2}','match');
    years = unique(str2double(string(yr)),'stable');

    intent = "lookup";
    if any(contains(ql,["growth","increase","percentage","percent","growth rate","grew","cagr","%"]))
        intent = "growth";
    elseif any(contains(ql,["difference","change","decrease","drop","decline","how much more","how much less"]))
        intent = "difference";
    elseif any(contains(ql,["compare","comparison","versus"," vs "]))
        intent = "compare";
    elseif any(contains(ql,["trend","trajectory","over time","history","all years","by year","every year"]))
        intent = "trend";
    end

    company = "";
    companies = unique(T.Company,'stable');
    [~,cord] = sort(strlength(companies),'descend');
    for i = 1:numel(cord)
        c = companies(cord(i));
        if contains(ql,lower(c))
            company = c;
            break;
        end
    end
end

function scores = scoreRows(C,q)
    qtok = tokenize(q);
    scores = zeros(height(C),1);
    for i = 1:height(C)
        d = lower(strjoin([C.Company(i),C.Section(i),C.TableTitle(i), ...
            C.Metric(i),C.RowLabel(i),C.ColumnHeader(i),string(C.FiscalYear(i))]," "));
        dtok = tokenize(d);
        scores(i) = sum(ismember(qtok,dtok));
    end
end

function t = tokenize(s)
    t = string(regexp(lower(char(s)),'[a-z0-9]+','match'));
    stop = ["what","was","were","the","is","in","of","for","from","to","a","an","how", ...
        "much","by","between","and","show","me","give","please","did","do","all","companies"];
    t = t(~ismember(t,stop));
end

function [a,c,v,badgeTxt,badgeKind,plotMeta] = answerFromEvidence(C,metric,years,intent)
    C = sortrows(C,{'Company','FiscalYear'});
    a = {};
    c = {'CALCULATION TRACE'};
    v = {'CITATIONS'};
    badgeTxt = 'VERIFIED';
    badgeKind = "pass";
    plotMeta = struct('mode',"none");

    companies = unique(C.Company,'stable');
    unitStr = char(C.Unit(1));

    if intent == "trend"
        series = cell(numel(companies),1);
        allYrs = unique(C.FiscalYear,'sorted');
        for ii = 1:numel(companies)
            S = sortrows(C(C.Company == companies(ii),:),'FiscalYear');
            series{ii} = struct('yrs',S.FiscalYear,'vals',S.Value);
            if numel(S.FiscalYear) >= 2
                delta = S.Value(end) - S.Value(1);
                pct = NaN; if S.Value(1) ~= 0, pct = 100*delta/S.Value(1); end
                nYrs = S.FiscalYear(end) - S.FiscalYear(1);
                cagr = NaN;
                if nYrs > 0 && S.Value(1) > 0 && S.Value(end) > 0
                    cagr = 100 * ((S.Value(end)/S.Value(1))^(1/nYrs) - 1);
                end
                a{end+1,1} = sprintf('%s: %s -> %s %s (%s%%, %d–%d, CAGR %s%%)', ...
                    char(companies(ii)),fmt(S.Value(1)),fmt(S.Value(end)),unitStr, ...
                    fmtSigned(pct),S.FiscalYear(1),S.FiscalYear(end),fmt(cagr));
                c = [c; {sprintf('%s: %s - %s = %s | %s%% | CAGR %s%%', ...
                    char(companies(ii)),fmt(S.Value(end)),fmt(S.Value(1)),fmtSigned(delta), ...
                    fmtSigned(pct),fmt(cagr))}]; %#ok<AGROW>
                v = [v; citation(S(1,:)); citation(S(end,:))]; %#ok<AGROW>
            else
                a{end+1,1} = sprintf('%s (FY %d): %s %s', ...
                    char(companies(ii)),S.FiscalYear(1),fmt(S.Value(1)),unitStr);
                v = [v; citation(S(1,:))]; %#ok<AGROW>
            end
        end
        v = [v; {'PASS: trend endpoints verified.'}];
        if numel(companies) > 1
            badgeTxt = 'COMPARED'; badgeKind = "multi";
        end
        plotMeta = struct('mode',"trend_line",'metric',metric,'unit',unitStr, ...
            'companies',companies,'series',{series},'allYears',allYrs);
        return;
    end

    if intent == "lookup"
        if numel(companies) == 1
            if ~isempty(years)
                Cr = C(C.FiscalYear == years(end),:);
            else
                Cr = C;
            end
            if isempty(Cr)
                a = {'Insufficient evidence for the requested year.'};
                badgeTxt = 'NO DATA'; badgeKind = "warn";
                return;
            end
            r = Cr(end,:);
            a = {sprintf('%s (%s, FY %d): %s %s', ...
                char(metric),char(r.Company),r.FiscalYear,fmt(r.Value),char(r.Unit))};
            c = [c; {'Direct lookup — no arithmetic required.'}];
            v = [v; citation(r); {'PASS: matches cited cell.'}];
            plotMeta = struct('mode',"single_context",'company',r.Company,'metric',metric, ...
                'unit',char(r.Unit),'yrs',C.FiscalYear,'vals',C.Value, ...
                'highlightYr',r.FiscalYear,'highlightVal',r.Value);
            return;
        else
            if ~isempty(years)
                targetYr = years(end);
                Cr = C(C.FiscalYear == targetYr,:);
            else
                targetYr = max(C.FiscalYear);
                Cr = C(C.FiscalYear == targetYr,:);
            end
            if isempty(Cr)
                a = {'Insufficient evidence for the requested year.'};
                badgeTxt = 'NO DATA'; badgeKind = "warn";
                return;
            end
            Cr = sortrows(Cr,'Value','descend');
            a = {sprintf('%s (FY %d) — Leader: %s (%s %s)', ...
                char(metric),targetYr,char(Cr.Company(1)),fmt(Cr.Value(1)),unitStr)};
            for ii = 1:height(Cr)
                c = [c; {sprintf('%d. %s: %s %s',ii,char(Cr.Company(ii)),fmt(Cr.Value(ii)),char(Cr.Unit(ii)))}]; %#ok<AGROW>
                v = [v; citation(Cr(ii,:))]; %#ok<AGROW>
            end
            v = [v; {'PASS: all company values verified.'}];
            badgeTxt = 'COMPARED'; badgeKind = "multi";
            plotMeta = struct('mode',"company_bar",'metric',metric,'year',targetYr, ...
                'unit',unitStr,'companies',Cr.Company,'values',Cr.Value);
            return;
        end
    end

    if numel(years) >= 2
        y1 = min(years); y2 = max(years);
    else
        ys = unique(C.FiscalYear,'sorted');
        if numel(ys) < 2
            a = {'Two reporting periods are required.'};
            c = [c; {'Skipped — only one year matched.'}];
            v = [v; {'FAIL: paired evidence incomplete.'}];
            badgeTxt = 'NO DATA'; badgeKind = "warn";
            return;
        end
        y1 = ys(end-1); y2 = ys(end);
    end

    pairedComp = string.empty(0,1);
    v1List = []; v2List = []; dList = []; pList = [];
    for ii = 1:numel(companies)
        Sc = C(C.Company == companies(ii),:);
        r1 = Sc(Sc.FiscalYear == y1,:);
        r2 = Sc(Sc.FiscalYear == y2,:);
        if isempty(r1) || isempty(r2), continue; end
        r1 = r1(1,:); r2 = r2(1,:);
        delta = r2.Value - r1.Value;
        pct = NaN; if r1.Value ~= 0, pct = 100*delta/r1.Value; end
        pairedComp(end+1,1) = companies(ii); %#ok<AGROW>
        v1List(end+1,1) = r1.Value; %#ok<AGROW>
        v2List(end+1,1) = r2.Value; %#ok<AGROW>
        dList(end+1,1) = delta; %#ok<AGROW>
        pList(end+1,1) = pct; %#ok<AGROW>
        v = [v; citation(r1); citation(r2)]; %#ok<AGROW>
    end

    if isempty(pairedComp)
        a = {sprintf('Missing paired records for FY %d and FY %d.',y1,y2)};
        c = [c; {'Skipped — incomplete pair.'}];
        v = [v; {'FAIL: paired source rows missing.'}];
        badgeTxt = 'FAIL'; badgeKind = "fail";
        return;
    end

    if numel(pairedComp) == 1
        if intent == "difference"
            a = {sprintf('%s (%s): %s %s (%d -> %d, %s -> %s)', ...
                char(metric),char(pairedComp(1)),fmtSigned(dList(1)),unitStr,y1,y2,fmt(v1List(1)),fmt(v2List(1)))};
        else
            a = {sprintf('%s (%s): %s -> %s %s (%s%%, %d -> %d)', ...
                char(metric),char(pairedComp(1)),fmt(v1List(1)),fmt(v2List(1)),unitStr,fmtSigned(pList(1)),y1,y2)};
        end
        c = [c; { ...
            sprintf('1. FY %d = %s %s',y1,fmt(v1List(1)),unitStr); ...
            sprintf('2. FY %d = %s %s',y2,fmt(v2List(1)),unitStr); ...
            sprintf('3. Delta   = %s - %s = %s',fmt(v2List(1)),fmt(v1List(1)),fmtSigned(dList(1))); ...
            sprintf('4. Change  = (%s / %s) x 100 = %s%%',fmt(dList(1)),fmt(v1List(1)),fmtSigned(pList(1)))}];
        v = [v; {'PASS: both source rows verified.'}];
        plotMeta = struct('mode',"pair_bar",'company',pairedComp(1),'metric',metric, ...
            'y1',y1,'y2',y2,'v1',v1List(1),'v2',v2List(1),'pct',pList(1),'unit',unitStr);
    else
        if intent == "growth"
            [~,ord] = sort(pList,'descend','MissingPlacement','last');
        elseif intent == "difference"
            [~,ord] = sort(dList,'descend','MissingPlacement','last');
        else
            [~,ord] = sort(v2List,'descend','MissingPlacement','last');
        end
        pairedComp = pairedComp(ord);
        v1List = v1List(ord); v2List = v2List(ord);
        dList = dList(ord); pList = pList(ord);

        a = {sprintf('%s (%d -> %d) — Top: %s (%s%%)', ...
            char(metric),y1,y2,char(pairedComp(1)),fmtSigned(pList(1)))};
        for ii = 1:numel(pairedComp)
            a{end+1,1} = sprintf('  %s: %s -> %s %s (%s%%)', ...
                char(pairedComp(ii)),fmt(v1List(ii)),fmt(v2List(ii)),unitStr,fmtSigned(pList(ii)));
            c = [c; {sprintf('%d. %s: %s - %s = %s (%s%%)', ...
                ii,char(pairedComp(ii)),fmt(v2List(ii)),fmt(v1List(ii)), ...
                fmtSigned(dList(ii)),fmtSigned(pList(ii)))}]; %#ok<AGROW>
        end
        v = [v; {'PASS: all paired rows verified.'}];
        badgeTxt = 'COMPARED'; badgeKind = "multi";
        plotMeta = struct('mode',"multi_pair_bar",'metric',metric,'y1',y1,'y2',y2, ...
            'companies',pairedComp,'v1',v1List,'v2',v2List,'unit',unitStr);
    end
end

function out = citation(r)
    out = { ...
        sprintf('%s | FY %d | p.%d | %s',char(r.Company),r.FiscalYear,r.Page,char(r.Cell)); ...
        sprintf('  %s | %s / %s',char(r.TableTitle),char(r.RowLabel),char(r.ColumnHeader))};
end

function s = nonEmpty(val,fallback)
    if strlength(strtrim(string(val))) == 0
        s = string(fallback);
    else
        s = string(val);
    end
end

function s = fmt(x)
    if ~isfinite(x)
        s = 'N/A';
        return;
    end
    neg = x < 0;
    raw = sprintf('%.2f',abs(x));
    parts = split(string(raw),".");
    intPart = char(parts(1));
    decPart = char(parts(2));
    n = numel(intPart);
    out = '';
    for k = 1:n
        out(end+1) = intPart(k); %#ok<AGROW>
        remDigits = n - k;
        if remDigits > 0 && mod(remDigits,3) == 0
            out(end+1) = ','; %#ok<AGROW>
        end
    end
    if neg
        s = ['-' out '.' decPart];
    else
        s = [out '.' decPart];
    end
end

function s = fmtSigned(x)
    if ~isfinite(x)
        s = 'N/A';
    elseif x > 0
        s = ['+' fmt(x)];
    else
        s = fmt(x);
    end
end

function safeSetProp(h,propName,val)
    try
        if isprop(h,propName)
            h.(propName) = val;
        end
    catch
    end
end

function safeSetDataTips(h,unitStr)
    try
        if isprop(h,'DataTipTemplate') && ~isempty(h.DataTipTemplate)
            if numel(h.DataTipTemplate.DataTipRows) >= 2
                h.DataTipTemplate.DataTipRows(2).Format = ['%.2f ' char(unitStr)];
            end
        end
    catch
    end
end

function safeSetColumnSortable(tbl,flag)
    try
        if isprop(tbl,'ColumnSortable')
            tbl.ColumnSortable = logical(flag);
        end
    catch
    end
end

function row = getDisplayedRow(tbl,fallbackTbl,rowIdx)
    row = [];
    try
        if isprop(tbl,'DisplayData') && istable(tbl.DisplayData) && height(tbl.DisplayData) >= rowIdx
            dispRow = tbl.DisplayData(rowIdx,:);
            keyCols = ["Company","FiscalYear","Metric","Cell"];
            if all(ismember(keyCols,string(dispRow.Properties.VariableNames))) && ...
               all(ismember(keyCols,string(fallbackTbl.Properties.VariableNames)))
                ix = fallbackTbl.Company == dispRow.Company & ...
                     fallbackTbl.FiscalYear == dispRow.FiscalYear & ...
                     fallbackTbl.Metric == dispRow.Metric & ...
                     fallbackTbl.Cell == dispRow.Cell;
                if any(ix)
                    row = fallbackTbl(find(ix,1,'first'),:);
                    return;
                end
            end
            row = dispRow;
            return;
        end
    catch
    end
    if istable(fallbackTbl) && height(fallbackTbl) >= rowIdx
        row = fallbackTbl(rowIdx,:);
    end
end
