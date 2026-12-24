const P = {
bot:'M12 3v3M6 8h12a2 2 0 012 2v6a2 2 0 01-2 2H6a2 2 0 01-2-2v-6a2 2 0 012-2zM9 12v2M15 12v2', chat:'M4 5h16v11H9l-5 4z', gauge:'M4 17a8 8 0 1116 0M12 17l4-5', timer:'M12 6a8 8 0 100 16 8 8 0 000-16M12 10v4l3 2M9 2h6', bell:'M6 16v-5a6 6 0 0112 0v5l2 2H4zM10 21h4',
term:'M4 6l5 5-5 5M11 18h8', globe:'M12 3a9 9 0 100 18 9 9 0 000-18M3 12h18M12 3c-6 6-6 12 0 18 6-6 6-12 0-18', app:'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z', note:'M6 3h12v18H6zM9 8h6M9 12h6', mail:'M3 6h18v12H3zM3 7l9 7 9-7', cal:'M4 5h16v15H4zM4 10h16M9 3v4M15 3v4', hammer:'M14 4l6 6-3 3-6-6zM12 9l-9 9 3 3 9-9',
folder:'M3 6h7l2 3h9v10H3z', home:'M3 11l9-7 9 7M6 10v10h12V10', down:'M12 4v11M7 11l5 5 5-5M5 20h14', branch:'M7 4v16M7 14c8 0 10-3 10-8M17 4v2', stack:'M12 3l9 5-9 5-9-5zM3 14l9 5 9-5',
play:'M8 5l11 7-11 7z', prev:'M18 6l-9 6 9 6zM6 6v12', nxt:'M6 6l9 6-9 6zM18 6v12', vol:'M4 9h4l5-4v14l-5-4H4zM16 9a4 4 0 010 6M19 6a8 8 0 010 12', mute:'M4 9h4l5-4v14l-5-4H4zM17 9l5 6M22 9l-5 6', sun:'M12 8a4 4 0 100 8 4 4 0 000-8M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.500 17.500L19 19M5 19l1.500-1.500M17.500 6.500L19 5',
screen:'M3 5h18v12H3zM8 21h8', rocket:'M5 15c0-6 5-11 14-11 0 9-5 14-11 14zM5 15l-2 4 4-2', shot:'M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4', rec:'M12 4a8 8 0 100 16 8 8 0 000-16M12 9a3 3 0 100 6 3 3 0 000-6', lock:'M6 11h12v9H6zM9 11V7a3 3 0 016 0v4', wave:'M4 10v4M8 6v12M12 3v18M16 7v10M20 10v4',
clock:'M12 3a9 9 0 100 18 9 9 0 000-18M12 7v5l4 2', batt:'M3 8h16v8H3zM21 11v2M6 11v2M9 11v2M12 11v2', chip:'M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4', check:'M5 13l4 4 10-10', clip:'M8 5h8M9 3h6v4H9zM6 5v16h12V5', gap:'M4 12h16M4 8v8M20 8v8', line:'M12 4v16', heart:'M12 20C2 13 4 5 9 5c2 0 3 2 3 2s1-2 3-2c5 0 7 8-3 15z', access:'M12 3a2 2 0 100 4 2 2 0 000-4M4 9l8 1 8-1M12 10v5l-4 6M12 15l4 6', disk:'M4 6h16v12H4zM4 13h16M16 16h1'
};
const G = { // symbol: [path, filled, colour]
folder:['M3 6.500a1.500 1.500 0 011.500-1.500h4.700l2 2H19.500A1.500 1.500 0 0121 8.500v9a1.500 1.500 0 01-1.500 1.500h-15A1.500 1.500 0 013 17.500z',1,'#0A84FF'], globe:['M12 3a9 9 0 100 18 9 9 0 000-18M3 12h18M12 3c-5 5.500-5 12.500 0 18 5-5.500 5-12.500 0-18M5 7.500h14M5 16.500h14',0,'#0A84FF'], grid:['M4 5.500A1.500 1.500 0 015.500 4h4A1.500 1.500 0 0111 5.500v4A1.500 1.500 0 019.500 11h-4A1.500 1.500 0 014 9.500zM13 5.500A1.500 1.500 0 0114.500 4h4A1.500 1.500 0 0120 5.500v4a1.500 1.500 0 01-1.500 1.500h-4A1.500 1.500 0 0113 9.500zM4 14.500A1.500 1.500 0 015.500 13h4a1.500 1.500 0 011.500 1.500v4A1.500 1.500 0 019.500 20h-4A1.500 1.500 0 014 18.500zM13 14.500a1.500 1.500 0 011.500-1.500h4a1.500 1.500 0 011.500 1.500v4a1.500 1.500 0 01-1.500 1.500h-4a1.500 1.500 0 01-1.500-1.500z',1,'#0A84FF'],
stack:['M12 3l9 4.500-9 4.500-9-4.500zM5 11.500l7 3.500 7-3.500 2 1-9 4.500-9-4.500zM5 16l7 3.500L19 16l2 1-9 4.500L3 17z',1,'#FFFFFF'], sun:['M12 8a4 4 0 100 8 4 4 0 000-8M12 2.500v2M12 19.500v2M2.500 12h2M19.500 12h2M5.300 5.300l1.400 1.400M17.300 17.300l1.400 1.400M5.300 18.700l1.400-1.400M17.300 6.700l1.400-1.400',0,'#FFFFFF'], vol:['M3 9.500h3.500L11 5.500v13L6.500 14.500H3zM14.500 9a4.500 4.500 0 010 6M17.500 6.500a8 8 0 010 11',2,'#FFFFFF'], dots:['M6 12h.01M12 12h.01M18 12h.01',3,'#FFFFFF'],
term:['M5 7l5 5-5 5M12 17h7',0,'#FFFFFF'], compass:['M12 3a9 9 0 100 18 9 9 0 000-18M15.500 8.500l-2 5-5 2 2-5z',0,'#64B5FF'], wave:['M4 10v4M8 6v12M12 3v18M16 7v10M20 10v4',0,'#C58BFF'], app:['M7 4h10a3 3 0 013 3v10a3 3 0 01-3 3H7a3 3 0 01-3-3V7a3 3 0 013-3M9 12h6M12 9v6',0,'#B4B2BE'],
note:['M6 3h12v18H6zM9 8h6M9 12h6M9 16h3',0,'#FFD60A'], mail:['M3 6h18v12H3zM3 7l9 7 9-7',0,'#5AB0FF'], cal:['M4 5h16v15H4zM4 10h16M9 3v4M15 3v4',0,'#FF6961'], hammer:['M14 4l6 6-3 3-6-6zM12 9l-9 9 3 3 9-9',0,'#5AB0FF'], calc:['M6 3h12v18H6zM9 7h6M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01',0,'#FF9F0A'],
car:['M5 11l1.700-4.500A2 2 0 018.600 5h6.800a2 2 0 011.900 1.500L19 11a2 2 0 012 2v5h-3v-2H6v2H3v-5a2 2 0 012-2M7 11h10l-1.200-3.500H8.200z',1,'#FFFFFF'], scooter:['M14 5h3l1.800 9M5.500 15.500a2.500 2.500 0 100 5 2.500 2.500 0 000-5M19 15.500a2.500 2.500 0 100 5 2.500 2.500 0 000-5M8 18h6c0-3 1.500-5 4-5.500',0,'#FFD60A'], game:['M7 8h10a5 5 0 014.800 6.300c-.6 2.500-1.300 3.700-2.800 3.700-1.300 0-2-1.500-3-3H8c-1 1.500-1.700 3-3 3-1.500 0-2.200-1.200-2.800-3.700A5 5 0 017 8',1,'#BF5AF2'], paint:['M12 3a9 9 0 100 18c2 0 2-1.500 1.500-2.500S13.500 16 15 16h2.500A3.500 3.500 0 0021 12.500C21 7 17 3 12 3M7.500 11h.01M10 7.500h.01M14.500 7.500h.01',0,'#40C8E0'], bag:['M6 8h12l1.300 11.500a1.500 1.500 0 01-1.500 1.500H6.200a1.500 1.500 0 01-1.500-1.500zM9 10V7a3 3 0 016 0v3',0,'#64D2FF'],
shot:['M4 8V5.500A1.500 1.500 0 015.500 4H8M16 4h2.500A1.500 1.500 0 0120 5.500V8M20 16v2.500a1.500 1.500 0 01-1.500 1.500H16M8 20H5.500A1.500 1.500 0 014 18.500V16',0,'#FFFFFF'], rec:['M12 3a9 9 0 100 18 9 9 0 000-18M12 8.500a3.500 3.500 0 100 7 3.500 3.500 0 000-7',0,'#FF453A'], clip:['M8 5H6v16h12V5h-2M9 3h6v4H9z',0,'#FFFFFF'], pulse:['M3 12h4l3-7 4 14 3-7h4',0,'#30D158'], win:['M3 5h11v8H3zM16 5h5v5h-5zM3 15h7v4H3zM12 15h9v4h-9z',0,'#FFFFFF'], clock:['M12 3a9 9 0 100 18 9 9 0 000-18M12 7v5l3 2',0,'#FFFFFF'], line:['M12 4v16',0,'#8E8E93'], bot:[P.bot,0,'#EE9A78'], play:['M8 5l11 7-11 7z',1,'#FFFFFF'], gauge:[P.gauge,0,'#30D158']
};
// [id, name, what it does, width in points, kind, symbol, label, picture index]
const ic = (id, n, d, g, i) => [id, n, d, 32, 'icon', g, '', i], lb = (id, n, d, g, w, i) => [id, n, d, w, 'label', g, n, i];
const CATS = [
['agents','Agents','Claude, ChatGPT, usage','bot','#EE9A78',[['claude','Claude','Live card. Hold for its menu',166,'card','bot','Claude',0],['chatgpt','ChatGPT','Live card. Hold for its menu',166,'card','bot','ChatGPT',1],['ctimer','Task timer','How long Claude has worked',70,'chip','clock',''],['cses','Session usage','Your 5 hour limit',100,'chip','gauge',''],['cweek','Weekly usage','Your 7 day limit',124,'chip','gauge','']]],
['apps','Apps','Open with one tap','app','#9A8CFF',[['appsmenu','Apps menu','Opens the row of apps',32,'icon','grid',''],ic('terminal','Terminal','Opens it at your project','term',9),ic('safari','Safari','Your browser','compass'),ic('finder','Finder','Your files','app',11),ic('xcode','Xcode','Build things','hammer',12),ic('notes','Notes','Quick jot','note',13),ic('mail','Mail','Inbox','mail',14),ic('appstore','App Store','Get apps','app',15),ic('calculator','Calculator','Sums','calc',16),ic('calendar','Calendar','Today','cal',17)]],
['web','Web apps','Your seven sites','globe','#64D2FF',[['webmenu','Web Apps menu','Opens the row of sites',32,'icon','globe',''],ic('youtube','YouTube','Opens in Safari','play',2),ic('tiktok','TikTok','Opens in Safari','play',3),ic('facebook','Facebook','Opens in Safari','globe',4),ic('instagram','Instagram','Opens in Safari','globe',5),ic('x','X','Opens in Safari','globe',6),ic('cloudflare','Cloudflare','Your dashboard','globe',7),ic('supabase','Supabase','Your dashboard','globe',8)]],
['files','Folders','Jump straight in','folder','#0A84FF',[['foldermenu','Folders menu','Opens the row of folders',32,'icon','folder',''],lb('home','Home','Your home folder','folder',84,18),lb('desktop','Desktop','Desktop folder','folder',96,19),lb('downloads','Downloads','Latest files','folder',108,20),lb('documents','Documents','Your documents','folder',112,21),lb('pictures','Pictures','Your pictures','folder',94,22)]],
['projects','Projects','Green dot means all saved','stack','#FFB86B',[['projects','Projects menu','Opens the row of projects',96,'label','stack','Projects ⌄'],lb('mk','My app','Finder, Claude, GitHub and more','car',134),lb('shift','Website','Finder, Claude, GitHub and more','scooter',112),lb('ride','my-app','Finder, Claude, GitHub and more','game',134),lb('vulca','Studio','Finder, Claude, GitHub and more','paint',118),lb('matz','Shop','Finder, Claude, GitHub and more','bag',106)]],
['media','Sound and screen','Play, volume, brightness','play','#6BD28A',[['media','Playback','Back, play or pause, skip',90,'media','play',''],['volume','Volume','Tap for a full slider',32,'icon','vol',''],['bright','Brightness','Tap for a full slider',32,'icon','sun',''],ic('siri','Siri','Ask it something','wave',10)]],
['tools','Tools','Screenshot, record, notes','sun','#FFD60A',[['tools','Tools menu','Opens the row of tools',32,'icon','dots',''],lb('shot','Screenshot','Copy part of the screen','shot',112),lb('record','Record','Screen recording','rec',86,23),lb('clipb','Clipboard','Peek at what you copied','clip',102),lb('activity','Activity Monitor','See what is busy','pulse',138,24),lb('mission','Mission Control','All your windows','win',134,25)]],
['info','Clock and battery','Time and charge','clock','#C4B8FF',[['clock','Clock and battery','Time, percent, turns green on charge',62,'clock','clock','']]],
['extra','Dividers','Thin lines between groups','line','#FF8FB8',[['sep1','Divider 1','After the Claude card',4,'sep','line',''],['sep2','Divider 2','After the ChatGPT card',4,'sep','line',''],['sep3','Divider 3','Before brightness',4,'sep','line',''],['sep4','Divider 4','Before Siri',4,'sep','line','']]]
];
const ALL = {};
CATS.forEach(c => c[5].forEach(b => { ALL[b[0]] = { id:b[0], name:b[1], desc:b[2], w:b[3], kind:b[4], g:G[b[5]], text:b[6] || '', pic:b[7], agent:b[4] === 'card', tint:G[b[5]][2] }; }));
const BIG = ['claude','chatgpt','clock','sep1','sep2','ctimer','cses','cweek'], MAX = 1000;
const gapOf = (a, b) => BIG.includes(a) || BIG.includes(b) ? 8 : 3;
const widthOf = (id, opts) => { const b = ALL[id], o = opts[id] || {}, k = o.size === 'Small' ? .85 : o.size === 'Large' ? 1.25 : 1;
if (o.label !== undefined && b.kind !== 'chip' && !b.agent) return o.label ? Math.max(Math.round(b.w * k), 44 + o.label.length * 6) : b.w;
return b.agent ? Math.max(166, Math.round(b.w * k)) : b.kind === 'sep' ? 4 : Math.round(b.w * k); };
function arrange(ids, opts, pos) { // where each block really sits: its own place, nudged only when blocks would overlap
const w = ids.map(id => widthOf(id, opts)), g = i => gapOf(ids[i-1], ids[i]), x = [];
ids.forEach((id, i) => { x[i] = Math.max(i ? x[i-1] + w[i-1] + g(i) : 0, pos[id] || 0); });
for (let i = ids.length - 1, hi = MAX; i >= 0; i--) { x[i] = Math.min(x[i], hi - w[i]); hi = x[i] - (i ? g(i) : 0); }
if (x[0] < 0) ids.forEach((id, i) => { x[i] = i ? x[i-1] + w[i-1] + g(i) : 0; });
return x.map(Math.round);
}
const PRESETS = { 'My bar':['The built-in layout',['claude','sep1','chatgpt','sep2','terminal','safari','webmenu','foldermenu','appsmenu','projects','sep3','bright','volume','media','sep4','siri','tools','clock']], Focus:['Agents and the time',['claude','sep1','ctimer','cses','cweek','sep2','clock']], Music:['Playback up front',['media','volume','sep3','youtube','sep4','claude','clock']], 'Web day':['All your sites',['claude','sep1','youtube','tiktok','facebook','instagram','x','cloudflare','supabase','sep2','clock']], Projects:['Straight to the code',['claude','sep1','mk','shift','ride','vulca','matz','sep2','clock']], Minimal:['Just the two agents',['claude','sep1','chatgpt','sep2','clock']] };
// state: [title, extra, dot colour (null = the agent's own), card top (null = own), sprite column, robot movement, badge]
const PEN = 'M4 20l1-5L16 4l4 4L9 19z', BUB = 'M4 5h16v11H11l-5 4v-4H4z';
const MOODS = { Working:['Editing','my-app',null,null,1,'pace 2.8s ease-in-out infinite',PEN], Replying:['Replying','Chat',null,null,1,'hop 1.3s ease-in-out infinite',BUB], 'Needs you':['Approval','my-app','#F5B301','#4A3508',5,'shk 1.8s ease-in-out infinite',''], Done:['Completed','my-app','#30D158','#0E3B22',4,'hop 1.1s ease-in-out infinite',''], Dozing:['Dozing','getting sleepy','#8E8E93',null,6,'nod 4s ease-in-out infinite',''], Asleep:['Asleep','zzz','#8E8E93',null,6,'none',''] };
const col = n => (n / 6 * 100) + '%';
function face(b, s, o) { // everything one block needs to draw itself, same rules as the Touch Bar app
const cx = b.id === 'chatgpt', md = MOODS[s.mood || 'Working'], busy = md[4] === 1, acc = cx ? '#A78BFA' : '#E8845C', g = b.g, quiet = s.mood === 'Dozing' || s.mood === 'Asleep';
const chips = { ctimer:['Claude','','4:12','#FFFFFF',0], cses:['Session','','N/A','#FFFFFF',0], cweek:['Weekly','','N/A','#FFFFFF',0] }, c = chips[b.id] || [];
const text = o.label !== undefined ? o.label : b.text;
return { hm:new Date().toTimeString().slice(0, 5), card:b.agent, sep:b.kind === 'sep', box:b.kind === 'icon' || b.kind === 'label', media:b.kind === 'media', clock:b.kind === 'clock', chip:b.kind === 'chip',
ip:(b.pic || 0) / 27 * 100 + '%', img:b.pic !== undefined && !b.agent, gl:b.pic === undefined, d:g[0], gc:g[2], gf:g[1] === 1 || g[1] === 2 ? 'currentColor' : 'none', gw:g[1] === 3 ? 4 : g[1] === 1 ? 0 : 1.7, gs:b.kind === 'label' ? 20 : 22,
bg:o.color && o.color !== 'Default' ? BGS[o.color] : '#1C1C1E', text, showText:!!text && !b.agent, git:['mk','shift','ride','vulca','matz'].includes(b.id),
name:b.agent ? text : b.name, top:o.color && o.color !== 'Default' ? BGS[o.color] : md[3] || (cx ? '#201A34' : '#2F1E18'), edge:s.mood === 'Needs you' ? 'inset 0 0 0 1.8px #F5B301' : 'none', dot:md[2] || acc, sub:s.mood === 'Asleep' || s.mood === 'Dozing' ? md[0] : md[1], sw:b.w - 124, lw:b.w - 116, use:cx ? 0 : busy ? 35 : md[4] === 5 || md[4] === 4 ? 100 : 0, sweep:!cx && busy ? 'swp 2.1s ease-in-out infinite' : 'none', uc:cx ? '#A78BFA' : md[2] || acc,
fp:col(md[4]) + ' ' + (cx ? '100%' : '0%'), fa:busy ? 'none' : 'none', mv:md[5], badge:!!md[6], bd:md[6], acc, time:quiet ? '--:--' : cx ? '1:34' : '4:12', pc:cx ? '0%' : 'N/A',
ct:c[0], cr:c[1], cv:c[2], cc:c[3], cp:c[4], cbar:c[4] > 0 };
}
const BGS = { Default:'#1C1C1E', Coral:'#8A3F26', Grape:'#43308A', Forest:'#1F5A37', Ocean:'#155070', Cherry:'#7A2440' };
const STEPS = ['Welcome','Check your Mac','Your assistants','What gets installed','Permissions','Installing','All done'];
const INFO = [
['Meet VibeyBar','That strip up there is your new Touch Bar. It shows what your AI assistants are doing, with your own buttons next to them.',[
['live','bot','Watches your agents','Thinking, working, waiting or finished','Claude and ChatGPT get a card each. Vibey acts out what they are doing, dozes after two quiet minutes and falls asleep after five.'],
['yours','app','Your buttons','Apps, sites, folders, sound and more','Drag blocks on to the bar, rename them, recolour them and choose what holding one does.'],
['safe','lock','Stays on your Mac','No account, no tracking','Settings are plain files in the .devbar folder in your home folder. Nothing is sent to us.']]],
['Checking your Mac','Four quick checks before anything is copied.',[
['tb','screen','Touch Bar','Needed to show anything at all','VibeyBar draws on the Touch Bar of MacBook Pro models that have one. Without it there is nothing to draw on.'],
['os','chip','macOS version','Uses a system feature to stay on screen','Keeping a bar up over every app relies on a private macOS feature, so a major macOS update could break it until VibeyBar is updated.'],
['mtmr','app','Other Touch Bar apps','Only one can draw at a time','If MTMR is running, VibeyBar closes it so the two do not fight over the bar. It is not removed.'],
['disk','disk','Free space','Room for the app and its settings','The app, its pictures and your settings are only a few megabytes.']]],
['Who should Vibey watch?','Choose the assistants you use. You can change this any time.',[
['claude','bot','Claude','Claude Code and the Claude desktop app','Reads the small status files Claude Code writes, and looks for the Stop button in the desktop app. It does not read your messages. claude.ai in a browser is not covered yet.'],
['chatgpt','chat','ChatGPT and Codex','The desktop app and Codex sessions','Reads Codex session logs to see whether a task is running, and looks for the Stop button in the ChatGPT app.']]],
['What gets installed','Everything, listed. Switch off what you do not want.',[
['app','app','The Touch Bar app','Required. Lives in ~/.devbar','The program that draws the bar, plus its pictures and settings.'],
['login','rocket','Start at login','A LaunchAgent called com.devbar.pro','A small file in Library/LaunchAgents that starts the bar after a restart and restarts it if it crashes.'],
['status','gauge','Claude usage','Adds a status line to Claude Code','Adds one setting to Claude Code so it can save your usage percentages. Numbers only update when you use Claude Code in Terminal.'],
['hooks','branch','Agent hooks','Tell the bar when a task starts and ends','Small scripts that Claude Code and Codex run on events such as finishing or needing approval.']]],
['Permissions','You decide on all of these. After installing, VibeyBar asks for Accessibility and macOS asks for the rest when they are first needed.',[
['ax','access','Accessibility','See the Stop button and send media keys','Lets the app read button names in Claude and ChatGPT, and press play, pause and skip. It never types for you or approves anything.'],
['files','folder','Folders','Show git status for your projects','Only the project folders you pick. It reads whether there are uncommitted changes and never commits or deletes.'],
['auto','term','Automation','Open your projects in Terminal','macOS shows this the first time a project button opens Terminal.']]],
['Installing','Copying the files, setting things up and waking Vibey. It takes a few seconds.',[]],
['Vibey has moved in','Look up: your bar is ready. Want a quick tour? It takes five stops.',[
['tap','app','Tap a card','Jumps to that assistant','Tapping the Claude or ChatGPT card opens the app it belongs to.'],
['hold','stack','Hold a card','Opens its menu','The menu has your usage, the current task and shortcuts for that assistant.'],
['nap','heart','Leave it alone','Vibey has a nap','He dozes off after two quiet minutes and sleeps after five. He wakes up when an assistant starts working.']]]
];
const LOG = [[30,'down','Copying VibeyBar','into your home folder'],[55,'hammer','Putting the Touch Bar app in place','your permission is kept if it has not changed'],[70,'rocket','Setting up start at login','com.devbar.pro'],[85,'branch','Connecting your assistants','hooks and status line'],[100,'heart','Waking Vibey up','he is not a morning robot']];
const TOUR = [
['bar',420,230,'Your bar lives up here','This is what your Touch Bar will show. Hold any block and slide it left or right. Drag it off to remove it.'],
['side',340,300,'Everything is in this list','Nine groups of blocks, the same ones your Touch Bar uses. Click a group to open it.'],
['drawer',640,290,'The actual blocks','Hold one and drop it anywhere on the bar. Empty space is fine, even right in the middle.'],
['edit',720,200,'Edit mode','Turn this on, blocks start wiggling, and a click lets you change label, colour and size.'],
['apply',520,360,'Send it to your Mac','Press this when you like it and your real Touch Bar changes. That is the whole tour.']
];
const SAY = ['', '', 'psst', 'nice bar', 'drag me a friend', '', 'hi', 'still here'];
const QUIPS = ['Boop!','Hey, that is my face.','I was buffering, not sleeping.','Again! Again!','Ship it!','I live here rent free.'];
const send = (cmd, d) => { try { window.webkit.messageHandlers.vibey.postMessage({ cmd, ...d }); } catch (e) {} };
class Component extends DCLogic {
mac = {};
state = { screen:'install', step:0, on:{claude:true,chatgpt:true,app:true,login:true,status:true,hooks:true}, open:{}, pct:0, items:PRESETS['My bar'][1].slice(), pos:{}, mid:false, opts:{}, cat:'agents', sel:null, edit:false, tour:-1, drop:-1, ghost:'', mood:null, preset:'My bar', say:'hello!', applied:false, bits:[], err:'', msg:'', notes:[] };
rootRef = el => { this.root = el; };
get g() { return window.gsap; }
get calm() { return window.matchMedia('(prefers-reduced-motion: reduce)').matches; }
$(s) { return this.root ? this.root.querySelector(s) : null; }
$$(s) { return this.root ? Array.from(this.root.querySelectorAll(s)) : []; }
rect(el) { const r = this.root.getBoundingClientRect(), e = el.getBoundingClientRect(), k = r.width / 1280 || 1; return { x:(e.left-r.left)/k, y:(e.top-r.top)/k, w:e.width/k, h:e.height/k }; }
pt(ev) { const r = this.root.getBoundingClientRect(), k = r.width / 1280 || 1; return { x:(ev.clientX-r.left)/k, y:(ev.clientY-r.top)/k }; }
componentDidMount() {
window.vibeyNative = m => this.native(m); send('ready');
this.mv = e => this.move(e); this.up = e => this.drop(e);
window.addEventListener('pointermove', this.mv); window.addEventListener('pointerup', this.up); window.addEventListener('pointercancel', this.up);
this.boot = setInterval(() => { if (this.g && this.root) { clearInterval(this.boot); this.life(); } }, 60);
}
componentWillUnmount() { cancelAnimationFrame(this.raf); if (this.v) this.v.r.dispose(); window.removeEventListener('pointermove', this.mv); window.removeEventListener('pointerup', this.up); window.removeEventListener('pointercancel', this.up); [this.boot,this.inst,this.walk].forEach(clearInterval); }
life() {
const g = this.g; if (window.Flip) g.registerPlugin(window.Flip);
const btn = e => e.target.closest && e.target.closest('button');
this.root.addEventListener('pointerover', e => { const b = btn(e); if (b && !this.calm && !b.contains(e.relatedTarget)) g.to(b, { scale:1.05, y:-2, duration:.35, ease:'back.out(3)' }); });
this.root.addEventListener('pointerout', e => { const b = btn(e); if (b && !b.contains(e.relatedTarget)) g.to(b, { scale:1, y:0, duration:.25 }); });
this.root.addEventListener('click', e => { const b = btn(e); if (b && !this.calm) { g.fromTo(b, { scale:.88 }, { scale:1, duration:.6, ease:'elastic.out(1,0.4)' }); const i = b.querySelector('svg'); if (i) g.fromTo(i, { rotate:-25 }, { rotate:0, duration:.7, ease:'elastic.out(1,0.3)' }); } });
if (!this.calm) {
this.$$('[data-star]').forEach(s => g.to(s, { y:'random(-40,40)', x:'random(-30,30)', opacity:'random(.1,.7)', duration:'random(3,7)', repeat:-1, yoyo:true, repeatRefresh:true, ease:'sine.inOut' }));
this.walk = setInterval(() => this.stroll(), 5000);
}
this.start3d(); this.enter();
}
alive() {
const g = this.g; if (!g || this.calm) return;
const fresh = s => this.$$(s).filter(e => !e.dataset.live && (e.dataset.live = '1'));
fresh('[data-bob]').forEach(e => g.to(e, { y:-4, duration:1.1, repeat:-1, yoyo:true, ease:'sine.inOut' }));
fresh('[data-eyes]').forEach(e => g.to(e, { scaleY:.1, transformOrigin:'50% 50%', duration:.08, repeat:-1, yoyo:true, repeatDelay:3 }));
fresh('[data-orbit]').forEach(e => g.to(e, { rotation:e.dataset.orbit > 0 ? 360 : -360, svgOrigin:'165 450', duration:Math.abs(e.dataset.orbit), repeat:-1, ease:'none' }));
fresh('[data-mini]').forEach((e, i) => g.to(e, { y:-2, duration:.7, delay:i*.2, repeat:-1, yoyo:true, ease:'sine.inOut' }));
fresh('[data-ant]').forEach(e => g.to(e, { scale:1.35, transformOrigin:'50% 50%', duration:.7, repeat:-1, yoyo:true }));
}
enter() { const g = this.g; if (!g) return; this.alive(); if (!this.calm) g.fromTo(this.$$('[data-in]'), { y:22, opacity:0 }, { y:0, opacity:1, duration:.45, stagger:.06, ease:'back.out(1.6)', clearProps:'transform,translate,rotate,scale,opacity' }); }
floor() { return 950; }
stroll() {
const s = this.state; if (!this.v || s.screen !== 'app' || s.tour >= 0 || s.mood) return;
const lo = this.floor(); this.v.go(lo + Math.random() * (1190 - lo), 788, 150);
this.setState({ say:SAY[Math.floor(Math.random()*SAY.length)] });
}
place() {
const v = this.v, s = this.state; if (!v) return;
if (s.screen === 'install') { v.go(1115, 716, 338, this.calm); v.mood = ['wave','idle','talk','idle','talk','work','dance'][s.step]; }
else if (s.tour >= 0) { const t = TOUR[s.tour], el = this.$('[data-t="' + t[0] + '"]'); v.go(t[1] + 85, t[2] + 200, 205, this.calm); v.mood = 'point'; if (el) { const r = this.rect(el); v.aim = { x:r.x + r.w/2, y:r.y + r.h/2 }; } }
else { const lo = this.floor(), x = Math.max(lo, Math.min(1190, v.to.x)); v.go(x, 788, 150, this.calm); v.mood = ({Working:'work',Replying:'talk','Needs you':'alert',Done:'dance',Dozing:'doze',Asleep:'sleep'})[s.mood] || 'idle'; }
if (this.calm && v.mood !== 'point') v.mood = 'idle';
}
start3d() {
const c = this.$('[data-v3]'); if (!c || !window.Vibey3D) return;
try { this.v = new window.Vibey3D(c, 1280, 800, Math.min(2, window.devicePixelRatio || 1)); } catch (e) { return; }
this.v.go(1115, 1040, 338, true); this.place(); let last = performance.now();
const loop = now => { this.raf = requestAnimationFrame(loop); const v = this.v; v.tick(Math.min(.05, (now - last) / 1000)); last = now;
const s = this.state, hit = this.$('[data-hit]'), say = this.$('[data-say]'), z = v.size; if (!hit || !say) return;
hit.style.visibility = s.tour >= 0 && s.screen === 'app' ? 'hidden' : 'visible'; hit.style.width = z*.8 + 'px'; hit.style.height = z + 'px'; hit.style.transform = 'translate(' + (v.x - z*.4) + 'px,' + (v.y - z) + 'px)';
say.style.visibility = s.say && s.tour < 0 ? 'visible' : 'hidden';
const w = say.offsetWidth, h = say.offsetHeight, big = s.screen === 'install'; const x = big ? v.x - w/2 : v.x > 1000 ? v.x - z*.45 - w : v.x + z*.45, y = big ? v.y - z - h - 14 : v.y - z*.62 - h/2;
say.style.transform = 'translate(' + x + 'px,' + y + 'px)'; };
this.raf = requestAnimationFrame(loop);
}
componentDidUpdate() {
const prev = this.last || {}; this.last = { ...this.state };
const s = this.state, g = this.g; if (!g) return;
this.alive(); requestAnimationFrame(() => this.place());
if (prev.screen !== s.screen || prev.step !== s.step || prev.sel !== s.sel) this.enter();
if (prev.cat !== s.cat && s.cat && !this.calm && s.tour < 0) { g.fromTo(this.$('[data-drawer]'), { x:-40, opacity:0 }, { x:0, opacity:1, duration:.35, ease:'back.out(1.4)', clearProps:'transform,translate,rotate,scale,opacity' }); g.fromTo(this.$$('[data-lib]'), { x:-24, opacity:0 }, { x:0, opacity:1, stagger:.04, duration:.3, clearProps:'transform,translate,rotate,scale,opacity' }); }
if (this.flip && window.Flip) { const f = this.flip; this.flip = null; window.Flip.from(f, { targets:this.$$('[data-bar]'), duration:.4, ease:'back.out(1.4)', onEnter:els => g.fromTo(els, { scale:0, y:30 }, { scale:1, y:0, duration:.5, ease:'back.out(2.5)' }) }); }
if (s.tour >= 0 && (prev.tour !== s.tour || prev.screen !== s.screen)) requestAnimationFrame(() => this.point());
}
point() {
const s = this.state, t = TOUR[s.tour], el = t && this.$('[data-t="' + t[0] + '"]'), spot = this.$('[data-spot]'), gd = this.$('[data-guide]'); if (!el || !spot || !gd) return;
const r = this.rect(el), g = this.g, d = this.calm ? 0 : .6;
g.to(spot, { left:r.x+2, top:r.y+2, width:r.w-4, height:r.h-4, duration:d, ease:'power3.inOut' });
g.to(gd, { x:t[1] + 185, y:t[2] + 20, duration:d, ease:'back.out(1.3)' });
}
rocket(done) {
const g = this.g, r = this.$('[data-rocket]'); if (!g || !r || this.calm) return done();
if (this.flying) return; this.flying = true;
g.to(this.$('[data-flame]'), { scale:1.6, transformOrigin:'100% 0%', duration:.08, repeat:14, yoyo:true });
g.timeline({ onComplete:() => { g.set(r, { autoAlpha:0 }); this.flying = false; } })
.set(r, { autoAlpha:1, x:80, y:760, scale:.6, rotation:0 })
.to(r, { x:230, y:640, scale:1.2, duration:.35, ease:'back.in(2)' })
.to(r, { x:1360, y:-160, scale:2.4, duration:.7, ease:'power3.in' }).add(done, .65);
}
party() {
this.setState({ bits:Array.from({length:46}, (_, i) => ({ c:['#EE9A78','#FFB86B','#6BD28A','#9A8CFF','#64D2FF','#FF8FB8'][i%6] })) });
setTimeout(() => { if (!this.g || this.calm) return; this.$$('[data-bit]').forEach(b => this.g.fromTo(b, { x:0, y:0, opacity:1, rotation:0 }, { x:'random(-520,520)', y:'random(-360,320)', rotation:'random(-540,540)', opacity:0, duration:'random(1,1.8)', ease:'power3.out' })); }, 60);
}
install() { this.setState({ step:5, pct:0, err:'', notes:[], say:'hammering away' }); send('install', { on:this.state.on }); }
native(m) {
if (m.type === 'state') {
this.mac = m; if (m.icons) document.documentElement.style.setProperty('--icons', 'url(' + m.icons + ')');
ALL.safari.pic = 27; const LK = [['diagnos','car'],['shift','scooter'],['ride','game'],['studio','paint'],['modz','bag']];
const pc = CATS.find(c => c[0] === 'projects'); pc[5] = [pc[5][0]];
m.projects.forEach(n => { const g = (LK.find(k => n.toLowerCase().includes(k[0])) || ['','folder'])[1], id = 'p:' + n, w = 51 + Math.round(n.length * 6.1); pc[5].push([id, n, 'Finder, Claude, GitHub and more', w, 'label', g, n]); ALL[id] = { id, name:n, desc:'Finder, Claude, GitHub and more', w, kind:'label', g:G[g], text:n, agent:false, tint:G[g][2] }; });
if (m.projects.length) PRESETS.Projects[1] = ['claude','sep1',...m.projects.slice(0, 5).map(n => 'p:' + n),'sep2','clock']; else delete PRESETS.Projects;
const next = { screen:m.setup ? 'app' : 'install', cat:null };
try { const j = JSON.parse(m.layout), names = {}; Object.keys(BGS).forEach(k => { names[BGS[k]] = k; }); const items = j.items.filter(id => ALL[id]); if (items.length) { next.items = items; next.preset = ''; next.opts = {}; next.pos = {}; for (const id in j.pos || {}) if (j.pos[id] >= 0) next.pos[id] = +j.pos[id]; for (const id in j.opts || {}) { const o = { ...j.opts[id] }; if (o.color) o.color = names[o.color] || 'Default'; next.opts[id] = o; } } } catch (e) {}
this.setState(next);
} else if (m.type === 'progress') this.setState({ pct:Math.max(this.state.pct, m.pct) });
else if (m.type === 'installed') { if (m.ok) { this.setState({ pct:100, step:6, notes:m.notes || [], say:'home sweet home' }); this.party(); } else this.setState({ err:m.error || 'Something went wrong', say:'uh oh' }); }
else if (m.type === 'applied') { if (m.ok) { this.setState({ applied:true, msg:'', say:'looking sharp' }); this.party(); } else this.setState({ msg:m.error, say:'hmm' }); }
}
layout() { const s = this.state, opts = {}; s.items.forEach(id => { const o = s.opts[id]; if (!o) return; const c = {}; if (o.label !== undefined) c.label = o.label; if (o.color && o.color !== 'Default') c.color = BGS[o.color]; if (o.size && o.size !== 'Medium') c.size = o.size; if (o.hold) c.hold = o.hold; if (Object.keys(c).length) opts[id] = c; }); return JSON.stringify({ items:s.items, opts, pos:this.fixed() }); }
openApp(tour) { send('finished'); this.setState({ screen:'app', tour:tour ? 0 : -1, cat:null, sel:null, say:'hello!' }); }
setItems(items, extra) { if (window.Flip && !this.calm) this.flip = window.Flip.getState(this.$$('[data-bar]')); this.setState({ items, applied:false, preset:'', ...extra }); }
down(id, from, e) { if (e.button > 0) return; const p = this.pt(e), z = this.rect(this.$('[data-strip]')), h = this.home().find(b => b.id === id); this.drag = { id, from, ...p, grab:from === 'bar' && h && p.y < z.y + 60 ? (p.x - z.x) / 1.235 - h.x : widthOf(id, this.state.opts) / 2, live:false }; }
move(e) {
if (!this.root) return; const d = this.drag, p = this.pt(e); if (this.v) this.v.eye = p; if (!d) return;
if (!d.live) { if (Math.hypot(p.x-d.x, p.y-d.y) < 6) return; d.live = true; this.setState({ ghost:ALL[d.id].name }); }
const gh = this.$('[data-ghost]'); gh.style.visibility = 'visible'; gh.style.transform = 'translate(' + (p.x-30) + 'px,' + (p.y-20) + 'px) rotate(-4deg)';
const z = this.rect(this.$('[data-strip]')); let x = -1, mid = false;
if (p.y > z.y - 40 && p.y < z.y + 77) {
const w = widthOf(d.id, this.state.opts), rest = this.home().filter(b => b.id !== d.id), end = MAX - w;
x = Math.max(0, Math.min(end, (p.x - z.x) / 1.235 - d.grab)); let best = 7;
[0, end, end/2, ...rest.map(b => b.x + b.w + gapOf(b.id, d.id)), ...rest.map(b => b.x - w - gapOf(b.id, d.id))].forEach(t => { if (t >= 0 && t <= end && Math.abs(t - x) < best) { best = Math.abs(t - x); this.snap = t; } });
if (best < 7) x = this.snap; mid = Math.abs(x - end/2) < 1; x = Math.round(x);
}
if (x !== this.state.drop) this.setState({ drop:x, mid });
}
home() { const s = this.state, x = arrange(s.items, s.opts, s.pos); return s.items.map((id, i) => ({ id, x:x[i], w:widthOf(id, s.opts) })); }
land(id, x) { // everyone stays put unless the block is dropped on top of them
const s = this.state, w = widthOf(id, s.opts), rest = this.home().filter(b => b.id !== id), i = rest.filter(b => b.x + b.w/2 < x + w/2).length;
rest.splice(i, 0, { id, x, w }); const pos = {}, items = rest.map(b => { pos[b.id] = b.x; return b.id; }), at = arrange(items, s.opts, pos);
items.forEach((k, n) => { pos[k] = at[n]; }); return { items, pos };
}
fixed(skip) { const pos = {}; this.home().forEach(b => { if (b.id !== skip) pos[b.id] = b.x; }); return pos; }
free(id) { // where a clicked block goes: after the last one, else the first hole it fits in, else make room at the end
const h = this.home(), w = widthOf(id, this.state.opts); let from = 0, prev = null, hole = -1;
for (const b of [...h, null]) { const lo = prev ? prev.x + prev.w + gapOf(prev.id, id) : 0, hi = b ? b.x - gapOf(id, b.id) : MAX; if (hi - lo >= w) { if (!b) return lo; if (hole < 0) hole = lo; } prev = b; }
return hole >= 0 ? hole : MAX - w;
}
drop() {
const d = this.drag; if (!d) return; this.drag = null;
const gh = this.$('[data-ghost]'); if (gh) gh.style.visibility = 'hidden';
if (!d.live) return;
this.dragged = Date.now(); const x = this.state.drop;
if (x >= 0) { const l = this.land(d.id, x); this.setItems(l.items, { pos:l.pos, drop:-1, mid:false }); }
else if (d.from === 'bar') this.setItems(this.state.items.filter(k => k !== d.id), { pos:this.fixed(d.id), drop:-1, mid:false, sel:null, say:'bye bye block' });
else this.setState({ drop:-1, mid:false });
}
click(id, from) {
if (Date.now() - (this.dragged || 0) < 250) return;
const s = this.state;
if (from === 'lib') { if (!s.items.includes(id)) { const l = this.land(id, this.free(id)); this.setItems(l.items, { pos:l.pos }); } else this.setState({ sel:id }); }
else this.setState({ sel:id });
}
renderVals() {
const s = this.state, app = s.screen === 'app', st = s.step, info = INFO[st];
const chip = on => ({ on, bg:on ? '#F4F2F7' : '#34323F', fg:on ? '#1B1A21' : '#F4F2F7' });
const tog = (k, key) => () => this.setState(x => ({ [key]:{ ...x[key], [k]:!x[key][k] } }));
let rows = info[2].map(([id, icon, name, sub, detail]) => {
const req = id === 'app' && st === 3, on = st === 1 || !!s.on[id];
const m = this.mac, chk = { tb:[m.touchbar, m.touchbar ? 'Found' : 'Not found'], os:[true, 'macOS ' + (m.os || '')], mtmr:[true, m.mtmr ? 'MTMR is on' : 'None running'], disk:[!(m.freeGB < 1), (m.freeGB || 0) + ' GB free'] }[id] || [true, ''], lab = st === 1 ? chk[1] : st === 4 ? 'Open settings' : req ? 'Required' : (on ? 'On' : 'Off');
return { d:P[icon], name, sub, detail, open:true, isText:st === 1 || (st === 3 && req), isSwitch:st === 2 || (st === 3 && !req), isBtn:st === 4, track:on ? '#4FB873' : '#4A4758', knob:on ? 20 : 0, on, label:lab, tap:req || st === 1 ? () => {} : st === 4 ? () => send('settings', { which:id }) : tog(id, 'on'), bg:on ? '#1F3A2A' : 'transparent', fg:on ? '#8EE8AA' : '#F4F2F7', line:on ? '#3E7A55' : '#6A6678', tint:st === 1 && !chk[0] ? '#FF9C92' : '#EE9A78', tc:chk[0] ? '#8EE8AA' : '#FF9C92' };
});
if (st === 5) rows = LOG.map(([at, icon, name, sub]) => ({ d:P[icon], name, sub, detail:'', open:false, isText:s.pct >= at, label:'Done', tc:'#8EE8AA', tint:s.pct >= at ? '#6BD28A' : '#77738A' }));
const held = this.drag && this.drag.live ? this.drag.id : '', now = held && s.drop >= 0 ? this.land(held, s.drop) : { items:s.items, pos:s.pos }, spots = arrange(now.items, s.opts, now.pos);
const shown = held && s.drop >= 0 && !s.items.includes(held) ? [...s.items, held] : s.items;
const bar = shown.map((id, i) => {
const b = ALL[id], o = s.opts[id] || {}, f = face(b, s, o), w = widthOf(id, s.opts);
return { ...f, id, aria:b.name, w, sw:w - 124, lw:w - 116, x:spots[now.items.indexOf(id)], op:held === id && s.drop < 0 ? .3 : 1, z:held === id ? 2 : 1, tr:held && held !== id && !this.calm ? 'left .18s ease-out' : 'none', sel:s.sel === id || held === id ? '0 0 0 1.5px #FFB86B' : 'none', wig:s.edit ? 'wig .28s ease-in-out ' + (i%3)*.07 + 's infinite' : 'none', down:e => this.down(id, 'bar', e), key:() => this.click(id, 'bar') };
});
const used = now.items.reduce((n, id, i) => n + widthOf(id, s.opts) + (i ? gapOf(now.items[i-1], id) : 0), 0);
const mine = bar.filter(b => (b.id !== 'claude' && b.id !== 'chatgpt') || s.on[b.id]), mineX = arrange(mine.map(b => b.id), s.opts, {});
const put = k => () => { const w = widthOf(s.sel, s.opts), l = this.land(s.sel, Math.round((MAX - w) * k)); this.setItems(l.items, { pos:l.pos }); };
const cat = CATS.find(c => c[0] === s.cat);
const sel = s.sel && s.items.includes(s.sel) ? ALL[s.sel] : null, so = sel ? s.opts[sel.id] || {} : {};
const set = patch => this.setItems(s.items, { opts:{ ...s.opts, [sel.id]:{ ...so, ...patch } }, preset:s.preset });
const touring = app && s.tour >= 0 && s.tour < TOUR.length;
const goTour = n => this.setState({ tour:n, sel:null, cat:n === 1 ? null : n === 2 ? 'agents' : this.state.cat });
return {
rootRef:this.rootRef, stars:Array.from({length:16}, (_, i) => ({ x:(i*97)%320, y:20+(i*131)%600, r:2+(i%4), c:['#EE9A78','#9A8CFF','#FFB86B','#F4F2F7'][i%4] })),
isInstall:!app, isApp:app,
restart:() => { this.setState({ err:'', screen:'install', step:0, pct:0, tour:-1, say:'again!' }); },
appVis:app ? 'visible' : 'hidden',
steps:STEPS.map((name, i) => ({ name, now:i === st ? 'step' : 'false', done:i < st, wt:i === st ? 600 : 400, fg:i <= st ? '#F4F2F7' : '#918E9E', dot:i < st ? '#6BD28A' : i === st ? '#EE9A78' : '#201F27', ring:i < st ? '#6BD28A' : i === st ? '#EE9A78' : '#55525F', line:i === 6 ? 'transparent' : i < st ? '#6BD28A' : '#3A3846' })),
barH:app ? 98 : 68, strip:app ? bar : mine.map((b, i) => ({ ...b, x:mineX[i], down:() => {}, key:() => {} })),
stepTitle:st === 5 && s.err ? 'That did not work' : info[0], stepText:st === 5 && s.err ? s.err : st === 6 && s.notes.length ? info[1] + ' ' + s.notes.join(' ') : info[1], rows, showBar:st === 5, pct:s.pct, say:s.say,
backVis:st > 0 && st < 5 ? 'visible' : 'hidden', back:() => this.setState({ step:st-1, open:{} }),
skipLabel:st === 6 ? 'Skip the tour' : 'Skip setup', skip:() => { this.rocket(() => this.openApp(false)); },
nextLabel:['Get started','Looks good','Continue','Continue','Install',s.err ? 'Try again' : s.pct + '%','Show me around'][st], nextOp:st === 5 && !s.err ? .5 : 1,
next:() => { if (st === 4 || (st === 5 && s.err)) this.install(); else if (st === 6) this.openApp(true); else if (st < 4) this.setState({ step:st+1, open:{}, say:['','let me look','pick your friends','the boring bit','you are in charge'][st+1] || '' }); },
bar, edit:s.edit, editLabel:s.edit ? 'Finish editing' : 'Edit mode', editBg:s.edit ? '#FFB86B' : '#26232C', editFg:s.edit ? '#1D1210' : '#F4F2F7',
toggleEdit:() => this.setState({ edit:!s.edit, sel:null, say:s.edit ? 'saved' : 'wiggle time' }),
zoneLine:s.drop >= 0 ? '#FFB86B' : 'rgba(255,255,255,.05)',
capW:Math.min(used, 1000)*1.185, capM:-Math.min(used, 1000)*1.185/2, capT:used + ' pt',
fitText:used <= MAX ? (MAX-used) + ' points free' : 'Too wide by ' + (used-MAX) + ' points, take something off', fitColor:used <= MAX ? '#8EE8AA' : '#FF9C92',
cats:CATS.map(c => { const on = s.cat === c[0], n = c[5].filter(b => s.items.includes(b[0])).length; return { name:c[1], sub:c[2], d:P[c[3]], tint:c[4], on, n:n ? n + ' on' : '', edge:on ? c[4] : 'transparent', bg:on ? '#2F2D39' : 'transparent', tap:() => this.setState({ cat:on ? null : c[0] }) }; }),
hasCat:true, catName:cat ? cat[1] : 'On your bar now', catText:cat ? 'Hold a block and drop it anywhere on the bar. A click adds it for you.' : 'In order, left to right. Click one to change it.',
lib:(cat ? cat[5].map(b => b[0]) : s.items.filter(id => ALL[id].kind !== 'sep')).map(id => { const b = ALL[id], in_ = s.items.includes(id), o = s.opts[id] || {}, f = face(b, s, o), w = (bar.find(x => x.id === id) || b).w; return { ...f, name:b.name, desc:b.desc, isAgent:b.agent, plain:!b.agent, text:b.agent ? f.name : b.kind === 'chip' ? f.cv : b.kind === 'clock' ? f.hm : f.text.length > 9 ? '' : f.text, bg:b.agent ? f.top : f.bg, used:cat ? (in_ ? 'On bar' : 'Add') : w + ' pt', uc:cat ? (in_ ? '#8EE8AA' : '#FFB86B') : '#A7A7B0', down:e => this.down(id, cat ? 'lib' : 'bar', e), key:() => this.click(id, 'lib') }; }),
hasSel:!!sel, selAgent:!!sel && sel.agent, msg:s.msg, hasMsg:!!s.msg, noSel:!sel, selName:sel ? sel.name : '', selDesc:sel ? sel.desc : '', selLabel:sel ? (so.label !== undefined ? so.label : sel.text) : '',
setLabel:e => set({ label:e.target.value.slice(0, 16) }), closeSel:() => this.setState({ sel:null }),
colors:Object.keys(BGS).map(n => ({ name:n, c:BGS[n], on:(so.color || 'Default') === n, line:(so.color || 'Default') === n ? '#FFB86B' : '#55525F', tap:() => set({ color:n }) })),
sizes:['Small','Medium','Large'].map(n => ({ name:n, ...chip((so.size || 'Medium') === n), tap:() => set({ size:n }) })),
holds:['Nothing','Open menu','Open the app'].map(n => ({ name:n, ...chip((so.hold || 'Open menu') === n), tap:() => set({ hold:n }) })),
goLeft:put(0), goMid:put(.5), goRight:put(1), dragOn:!!held, midC:s.mid ? '#FFB86B' : 'rgba(255,255,255,.28)', tidy:() => this.setItems(s.items, { pos:{}, say:'all tidy' }),
remove:() => this.setItems(s.items.filter(x => x !== s.sel), { pos:this.fixed(s.sel), sel:null, say:'poof' }),
presets:Object.keys(PRESETS).map(n => ({ name:n, sub:PRESETS[n][0], line:s.preset === n ? '#EE9A78' : '#3A3846', mini:PRESETS[n][1].filter(id => ALL[id].kind !== 'sep').slice(0, 9).map(id => { const b = ALL[id], g = b.g, p = b.pic !== undefined; return { d:g[0], c:g[2], gf:g[1] === 1 || g[1] === 2 ? 'currentColor' : 'none', gl:!p, img:p, ip:(b.pic || 0) / 27 * 100 + '%', w:b.agent ? 28 : 17 }; }), on:s.preset === n, bg:s.preset === n ? '#3A2A28' : '#24222C', fg:'#F4F2F7', tap:() => this.setItems(PRESETS[n][1].slice(), { pos:{}, preset:n, sel:null }) })),
moods:Object.keys(MOODS).map(n => ({ name:n, fp:col(MOODS[n][4]) + ' 0%', on:s.mood === n, line:s.mood === n ? '#EE9A78' : '#3A3846', bg:s.mood === n ? '#3A2A28' : '#24222C', tap:() => this.setState({ mood:s.mood === n ? null : n, say:s.mood === n ? '' : ({Working:'typing very fast',Replying:'blah blah blah','Needs you':'Oi! Over here!',Done:'We did it!',Dozing:'just resting my eyes',Asleep:'zzz'})[n] }) })),
apply:() => { if (used <= MAX) { this.setState({ msg:'' }); send('apply', { layout:this.layout() }); } else this.setState({ say:'too wide!', msg:'Too wide by ' + (used-MAX) + ' points. Take something off or make a block smaller.' }); }, applyLabel:s.applied ? 'Applied' : 'Apply to Touch Bar',
wander:!touring, poke:() => { if (this.v) this.v.poke(); this.setState({ say:QUIPS[Math.floor(Math.random()*QUIPS.length)] }); },
startTour:() => goTour(0), touring, tourTitle:touring ? TOUR[s.tour][3] : '', tourText:touring ? TOUR[s.tour][4] : '', tourCount:(s.tour+1) + ' of ' + TOUR.length,
tourLabel:s.tour === TOUR.length-1 ? 'Finish' : 'Next', tourNext:() => s.tour === TOUR.length-1 ? this.setState({ tour:-1 }) : goTour(s.tour+1), endTour:() => this.rocket(() => this.setState({ tour:-1 })),
ghost:s.ghost, bits:s.bits
};
}
}

const fit = () => { const k = Math.min(innerWidth / 1280, innerHeight / 800); stage.style.transform = 'translate(' + (innerWidth - 1280 * k) / 2 + 'px,' + (innerHeight - 800 * k) / 2 + 'px) scale(' + k + ')'; };
addEventListener('resize', fit); fit();
const page = mountPage(Component, document.getElementById('tpl'), document.getElementById('stage'));
