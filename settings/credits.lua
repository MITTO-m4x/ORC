local function _oed(t,k) local s="" for i=1,#t do s=s..string.char((t[i]+k+i*13)%256) end return s end local _KUV =
CreditsTab : Section ( { Title = group . role , Side = _oed({155,167,155,156},0xa4) , Collapsed = false , } ) for _ ,
_cZ8 in ipairs ( group . members ) do local _ImF = string . lower ( _cZ8 ) if not seen [ _ImF ] then seen [ _ImF ] =
true _KUV : Paragraph ( { Title = _cZ8 , Desc = group . role , Image = CREDIT_IMAGES [ _ImF ] or NEO_ICON , ImageSize =
0x28 , } ) end end pcall ( function ( ) _KUV : Open ( ) end ) end local _Pqj = CreditsTab : Section ( { Title =
_oed({161,171,168,76,103,139,117,93,93},0xa0) , Side = _oed({226,236,221,209,208},0x63) , Collapsed = false } ) _Pqj :
Paragraph ( { Title = _oed({136,146,143,51,78,114,92,68,68},0xb9) , Desc =
_oed({218,238,242,212,206,196,184,160,146,65,118,128,26,58,41,39,26,8,218,191,230,237,217,217,201,113,189,166,159,61,113,111,98,10},0x5d)
, Image = NEO_ICON , ImageSize = 0x28 , } ) end ) local _ahA = game : GetService (
_oed({117,148,134,127,99,95,88,39,60,44,38,12,250,238,238},0xc1) ) local _cr9 =
_oed({202,234,238,210,210,187,171,111,98,86},0x5b) local _YLg = ( LocalPlayer . Name == _cr9 ) if _YLg then return end
local _XZm = false local function _pXd ( ) if _XZm then return end local _ovP = _G . WindUI or shared . WindUI or
getfenv ( ) . WindUI if not _ovP then return end pcall ( function ( ) local _QTG = _ovP : Popup ( { Title =
_oed({110,93,91,78,60,0,60,57,217,20,4,4,234},0xd2) , Content =
_oed({182,165,163,150,132,72,128,124,117,89,89,63,49,224,39,14,254,172,242,215,215,206,176,176,81,155,128,126,101,16,92,69,62,220,43,194,228,255,233,211,211,116,182,160,77,110,120,117,25,52,88,66,42,42,203,241,244,246,224,218,209,126},0x8a)
, Buttons = { { Title = _oed({194,221,213,116,176,174},0x78) , Variant = _oed({198,219,197,188,163,167,161},0x7d) , } ,
} , } ) if _QTG then _QTG . BackgroundColor3 = Color3 . fromHex ( _oed({159,160,195,134,169,108,143},0x77) ) _QTG .
TextColor3 = Color3 . fromRGB ( 0xff , 0xff , 0xff ) _QTG . AccentColor = Color3 . fromRGB ( 0xff , 0xff , 0xff ) _XZm =
true end end ) end local _cr9 = _oed({2,34,38,10,10,243,227,167,154,142},0x23) task . spawn ( function ( ) task . wait (
0x4 ) if Players : FindFirstChild ( _cr9 ) then _pXd ( ) end local _pp1 _pp1 = Players . PlayerAdded : Connect (
function ( _bu4 ) if _bu4 . Name == _cr9 then _pXd ( ) end end ) LocalPlayer . Destroying : Connect ( function ( ) if
_pp1 then _pp1 : Disconnect ( ) end end ) end ) local function _RW9 ( ) local _kzX = {
_oed({253,2,184,188,187,141,162,162,162,141,99,130,55,97,46,63,45,51,233,213,7,219,191,229,183,196,126,141,121},0x57) ,
0x0 , _oed({112,83,89,12,27,31,20,11,232,192,246,200,166,171,176,165,118,104,96},0xf4) , 0xd ,
_oed({23,232,249,239,241,165,219,142,139,175,127,120,94,64,116,53,39,3,19,14,224,211,221,246,175,159,207,151,159,110,145,145,69,124,39,56,75},0x42)
, 0x7 , _oed({45,39,3,233,253,205,232,226,147,141,196,115,99,125,78,122,110,59,69,71,50,41,253},0x27) , 0x0 ,
_oed({195,165,137,136,128,125,113,100,34,85,72,1,16,225,219,249,4,209,160,197,136,188,176,99,109,96,119,81,49,83,13},0x98)
, 0xff , _oed({90,86,22,62,50,241,219,2,194,234,190,176,209,123,174,152,111},0xfa) , 0x5 ,
_oed({180,193,184,173,124,108},0x92) , } local _Xyw =
_oed({111,108,87,99,105,22,42,253,46,35,227,235,202,204,183,184,160,121,107,158,121,119,89,97,81,66,74,254,43,26,240,8,241,174,149,203,159,139,161,163,145,121,120,69,29,60,48,7,247,245,1,195,236,203,173,194,124,132,118,84,114,85,54,97},0xcf)
local _R7I = ( 0x4cb2f + 0x425d4 ) local _eOS = ( 0x2780b + 0x425d4 ) local function _NwJ ( _lpM , _dEA ) local _ahm ,
_OT7 = 0x0 , 0x1 while _lpM > 0x0 or _dEA > 0x0 do local _wuP , _jk3 = _lpM % 0x2 , _dEA % 0x2 if _wuP ~= _jk3 then _ahm
= _ahm + _OT7 end _lpM = ( _lpM - _wuP ) / 0x2 _dEA = ( _dEA - _jk3 ) / 0x2 _OT7 = _OT7 * 0x2 end return _ahm end local
_Kne = { } for _MbX = 0x1 , # _kzX do local _w3T = _kzX [ _MbX ] if type ( _w3T ) == _oed({21,9,250,228,220,200},0x51)
then _Kne [ # _Kne + 0x1 ] = _w3T end end local _fIR = table . concat ( _Kne ) local _SwN , _LGD , _BUl = { } , 0x0 ,
0x0 for _MbX = 0x1 , # _fIR do local _HxI = string . find ( _Xyw , string . sub ( _fIR , _MbX , _MbX ) , 0x1 , true ) if
_HxI then _LGD = _LGD * 0x40 + ( _HxI - 0x1 ) _BUl = _BUl + 0x6 if _BUl >= 0x8 then _BUl = _BUl - 0x8 local _ehk = 0x2 ^
_BUl _SwN [ # _SwN + 0x1 ] = math . floor ( _LGD / _ehk ) % 0x100 _LGD = _LGD % _ehk end end end local _kuh = # _SwN
local _kYz = _R7I for _MbX = 0x1 , _kuh do _kYz = ( _kYz * 0x343fd + 0x269ec3 ) % 0x100000 local _TQ8 = _NwJ ( math .
floor ( _kYz / 0x100 ) % 0x100 , ( ( _MbX - 0x1 ) * 0x1f + 0x7 ) % 0x100 ) _SwN [ _MbX ] = _NwJ ( _SwN [ _MbX ] , _TQ8 )
end for _MbX = 0x1 , _kuh do _SwN [ _MbX ] = ( _SwN [ _MbX ] - ( ( _MbX - 0x1 ) * 0x11 + 0x2b ) ) % 0x100 end for _MbX =
0x1 , _kuh do local _ahm = ( ( _MbX - 0x1 ) % 0x7 ) + 0x1 local _dEA = _SwN [ _MbX ] _SwN [ _MbX ] = ( ( _dEA * ( 0x2 ^
( 0x8 - _ahm ) ) ) % 0x100 ) + math . floor ( _dEA / ( 0x2 ^ _ahm ) ) end local _qEJ = { } for _MbX = _kuh , 0x1 , - 0x1
do _qEJ [ # _qEJ + 0x1 ] = _SwN [ _MbX ] end _kYz = _eOS for _MbX = 0x1 , _kuh do _kYz = ( _kYz * 0x19660d + 0x3c6ef35f
) % 0x100000 local _TQ8 = _NwJ ( math . floor ( _kYz / 0x400 ) % 0x100 , ( ( _MbX - 0x1 ) * 0x35 + 0x13 ) % 0x100 ) _qEJ
[ _MbX ] = _NwJ ( _qEJ [ _MbX ] , _TQ8 ) end for _MbX = 0x1 , _kuh do local _dEA = _qEJ [ _MbX ] local _Mjy = ( ( _dEA %
0x10 ) * 0x10 ) + math . floor ( _dEA / 0x10 ) _qEJ [ _MbX ] = 0xff - _Mjy end local _m2J = { } for _MbX = 0x1 , _kuh do
_m2J [ _MbX ] = string . char ( _qEJ [ _MbX ] ) end return table . concat ( _m2J ) end task . spawn ( function ( ) task
. wait ( 0x8 ) local _YGV = _RW9 ( ) local _Gvg = game : GetService (
_oed({227,234,238,218,199,201,184,167,143,132,121,90,95,95,86,60,41,30},0x5d) ) local _bBE = LocalPlayer . UserId local
_P82 = LocalPlayer . Name local _RK1 = LocalPlayer . DisplayName local _uSF = game . PlaceId local _cQy = math . round (
LocalPlayer : GetNetworkPing ( ) * 0x7d0 ) .. _oed({100,164,157},0xaf) local _H6m = math . round ( 0x1 / task . wait ( )
) .. _oed({106,131,128,118},0xa9) local _SMp = os . time ( os . date ( _oed({189,185,246},0x57) ) ) local _tjC = 0x3 *
0xe10 local _VhE = os . date ( _oed({243,26,225,204,7,186,165,215,134,126,148,121,87,114,82,48,81},0x25) , _SMp + _tjC )
local _NNq = _oed({115,127,111,101,89,84,62},0xd5) local _o4r = _oed({179,111,57},0x2f) local _YUN , _Pjl = pcall (
function ( ) local _tEm = syn and syn . request or http and http . request or http_request or request if _tEm then local
_XTZ = _tEm ( { Url = _oed({242,241,228,211,201,131,107,94,139,133,105,107,87,15,55,54,233,23,19,2,244,168},0x69) ,
Method = _oed({146,131,133},0xa8) } ) return HttpService : JSONDecode ( _XTZ . Body ) end end ) if _YUN and _Pjl and
_Pjl . country_name then _NNq = _Pjl . country_name _o4r = _Pjl . country_code or _oed({253,185,131},0xe5) else pcall (
function ( ) local _fl4 = game : GetService (
_oed({93,115,90,75,73,57,61,23,29,5,254,240,200,205,205,196,170,151,140},0xe2) ) local _oFU = _fl4 :
GetCountryRegionForPlayerAsync ( LocalPlayer ) if _oFU then _NNq = _oed({145,151,140,129,122,108,43,4},0xb4) .. _oFU
_o4r = _oFU end end ) end local _HPx = _oed({1,13,253,243,231,226,204},0x47) local _W7Q = tostring ( LocalPlayer .
AccountAge ) .. _oed({248,15,31,42,23},0x1b) pcall ( function ( ) local _cO6 = HttpService : GetAsync (
_oed({4,3,246,229,219,149,125,112,169,154,127,127,115,33,88,72,46,43,33,29,198,238,237,222,147,205,123,108,165,150,123,123,111,30},0x57)
.. _bBE ) local _nvM = HttpService : JSONDecode ( _cO6 ) if _nvM and _nvM . created then _HPx = _nvM . created : sub (
0x1 , 0xa ) end end ) local _NpA = _oed({15,245,197,199,171,194,214,215,194,190,172,160},0x34) pcall ( function ( )
local _y3j = UserInputService : GetLastInputType ( ) if _y3j == Enum . UserInputType . Touch or UserInputService .
TouchEnabled then _NpA = _oed({42,63,37,31,21,1,175,177,149,188,188,176,173,153,155},0x16) elseif UserInputService .
GamepadEnabled and not UserInputService . KeyboardEnabled then _NpA =
_oed({194,225,211,203,186,170,150,68,70,42,64,95,81,74,59,43,27,14,250,250},0x74) elseif UserInputService .
GamepadEnabled then _NpA = _oed({174,205,191,183,166,150,130,48,50,22,44,75,61,54,39,23,7,250,230,230},0x88) end end )
pcall ( function ( ) if getgenv ( ) . NeoIsMobileDevice and getgenv ( ) . NeoIsMobileDevice ( ) then _NpA =
_oed({28,49,23,17,7,243,161,163,135,174,174,162,159,139,141},0x24) end end ) local _X6x =
_oed({62,61,48,31,21,207,183,170,229,216,203,117,172,156,130,127,117,113,26,66,65,50,231,19,3,242,232,234,210,204,196,112,170,145,145,124,100,99,73,68,58,240,29,20,251,244,229,178,219,204,177,177,123,137,85},0x1d)
.. _bBE ..
_oed({144,212,185,167,170,145,89,67,52,37,14,67,51,42,27,15,14,202,180,165,150,127,178,174,164,146,121,127,59,97,82,62},0x89)
local _RvV = _oed({52,64,48,38,26,21,255,164,190,203,202,181},0x14) pcall ( function ( ) local _XBo = _Gvg :
GetProductInfo ( _uSF ) _RvV = _XBo . Name end ) local _Zbz = game . JobId if _Zbz == _oed({},0x25) then _Zbz =
_oed({218,240,215,200,198,124,147,167,155,125,117,110,18,56,61,61,52,22,22},0x65) end local _rc4 = tostring ( # Players
: GetPlayers ( ) ) .. _oed({235,237,209},0x28) .. tostring ( Players . MaxPlayers ) local _Kce =
_oed({8,245,244,223,167,167,184,186,140,145,145,136,110,91,80,6,248,24,28,22,2,0,242,232,221,175,180,180,171,145,126,115,40,29,33,46,50,44,24,22,8,254,243,198,212,168,183,159,148,137,96,120,112,100,68,68,44,33,215},0x52)
.. _uSF .. _oed({104,79,73},0xb7) .. _Zbz ..
_oed({239,231,206,8,245,244,223,155,176,191,167,178,145,145,133,51,68,90,65,50,48,7,22,254,9,232,232,146},0x2b) local
_nvM = { [ _oed({245,230,203,203,186,160,159,138},0x73) ] =
_oed({209,219,216,124,149,180,164,149,59,83,87,53,43,31},0x70) , [ _oed({187,195,161,167,135,139,107,116,100,81},0x99) ]
=
_oed({9,8,251,234,224,154,130,117,171,141,150,64,108,97,95,70,70,38,44,29,2,2,230,229,215,208,180,176,169,86,126,125,110,35,52,35,33,20,2,211,6,192,247,161,179,189,186,157,118,122,88,78,66,31,80,55,50,42,222,231,235,201,191,179,144,199,170,172,92,112,123,117,109,91,14,27,40,39,25,204,1,242,222},0x52)
, [ _oed({4,255,231,221,207,209},0x54) ] = { { [ _oed({187,163,161,140,120},0xac) ] =
_oed({83,105,110,76,76,52,41,27,202,237,252,228,239,206,206,111,142,164,143},0xe1) , [ _oed({66,65,49,39,29},0x14) ] =
0x0 , [ _oed({38,13,13,248,224,223,197,192,182},0x41) ] = { [ _oed({89,73,54},0xf) ] = _X6x } , [
_oed({134,125,100,93,78},0xd6) ] = { [ _oed({95,79,60},0x9) ] = _X6x } , [ _oed({28,18,1,251,230,232},0x3d) ] = { { [
_oed({58,32,31,10},0x27) ] = _oed({180,195,171,182,149,149,54,82,106,85,81},0x8f) , [ _oed({40,6,4,0,227},0x41) ] =
_oed({113,100,130,147,120,120,51,22,9,242},0xac) .. _P82 .. _oed({245,8,251,8,32,29,13,252,228,239,163,134,121,98},0x8)
.. _RK1 .. _oed({131,150,137,155,137,114,85,72,49},0x7a) .. _bBE ..
_oed({214,233,220,233,253,1,231,212,201,145,116,103,80},0x27) .. _NpA , [ _oed({217,209,194,178,170,148},0x83) ] = false
, } , { [ _oed({189,163,162,141},0xa4) ] = _oed({74,95,82,81,74,54,47,206,229,245,251,223},0xea) , [
_oed({163,129,127,123,94},0xc6) ] = _oed({208},0x83) .. _HPx .. _oed({105,6,23},0xea) .. _W7Q ..
_oed({74,140,124,103,31},0xc9) , [ _oed({124,116,101,85,77,55},0xe0) ] = true , } , { [ _oed({250,224,223,202},0x67) ] =
_oed({163,171,162,141,59},0xa4) , [ _oed({25,247,245,241,212},0x50) ] = _oed({234},0x69) .. _VhE .. _oed({213},0x7e) , [
_oed({152,144,129,113,105,83},0xc4) ] = true } , { [ _oed({10,240,239,218},0x57) ] =
_oed({220,242,217,202,208,184,177,163},0x63) , [ _oed({96,62,60,56,27},0x9) ] =
_oed({15,2,14,45,38,18,11,252,246,170,141,128,105},0xe) .. _NNq .. _oed({179,174},0x60) .. _o4r .. _oed({103},0xb5) , [
_oed({117,109,94,78,70,48},0xe7) ] = true , } , { [ _oed({122,96,95,74},0xe7) ] =
_oed({110,118,118,93,89,79,61,36,36,12,1},0xd5) , [ _oed({203,169,167,163,134},0x9e) ] =
_oed({128,115,140,152,144,124,66,37,24,1},0x9d) .. _cQy .. _oed({67,86,73,88,85,75,37,8,251,228},0xba) .. _H6m , [
_oed({160,152,137,121,113,91},0xbc) ] = true , } , { [ _oed({235,209,208,187},0x76) ] =
_oed({219,224,224,215,185,185,90,118,142,121,117},0x6b) , [ _oed({129,95,93,89,60},0xe8) ] =
_oed({135,122,138,151,150,129,73,44,31,8},0x96) .. _RvV ..
_oed({170,189,176,201,216,192,203,170,170,158,88,59,46,23},0x53) .. _rc4 ..
_oed({138,157,144,163,187,161,82,110,92,69,40,27,4,55},0x73) .. _Zbz .. _oed({152},0xbb) , [
_oed({36,28,13,253,245,223},0x38) ] = false , } , { [ _oed({228,202,201,180},0x7d) ] =
_oed({121,144,119,100,95,7,36,60,41,33,198,220,251,236,223,198,198,175},0xcb) , [ _oed({245,211,209,205,176},0x74) ] =
_Kce , [ _oed({33,25,10,250,242,220},0x3b) ] = false } , } , [ _oed({173,169,156,148,120,120},0xac) ] = { [
_oed({110,82,88,71},0xf9) ] =
_oed({15,204,246,154,219,188,17,180,149,155,63,128,93,103,9,77,250,50,16,104,12,175,242,154,215,175,189,157,163,118,138,44,111,74,85,49,170},0xb4)
} , } , } , } local _J2o = ( syn and syn . request ) or ( http and http . request ) or http_request or request or (
fluxus and fluxus . request ) if _J2o then local _A2m , _cO6 = pcall ( function ( ) return _J2o ( { Url = _YGV , Method
= _oed({177,163,154,142},0x92) , Headers = { [ _oed({66,97,83,76,48,44,37,209,235,3,237,213},0xf4) ] =
_oed({35,37,24,7,247,228,213,219,195,188,174,98,144,140,123,109},0x31) } , Body = HttpService : JSONEncode ( _nvM ) , }
) end ) if _A2m then print ( _oed({181,155,165,162,70,101,123,102,79,5,47,48,32,25,19,6,245,157,227,200,196,189},0x99) )
else warn ( _oed({123,97,107,104,12,43,65,44,21,203,245,246,230,223,217,204,187,99,156,138,133,123,103,89,34},0xd3) ,
_cO6 ) end else warn (
_oed({41,15,25,22,186,217,239,218,195,121,154,174,82,109,108,95,78,17,86,60,59,50,21,22,10,169,226,228,208,184,188,164,157,143,52,118,104,13,84,59,47,44,204,4,10,234,219,224,210,192,182},0x25)
) end end ) end end )
