package;

#if cpp
typedef Sound = backend.native.Sound;
#elseif js
typedef Sound = backend.web.Sound;
#else
#error "Sound supports only C++ and JavaScript targets."
#end
