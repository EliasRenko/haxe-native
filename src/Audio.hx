package;

#if cpp
typedef Audio = backend.native.Audio;
#elseif js
typedef Audio = backend.web.Audio;
#else
#error "Audio supports only C++ and JavaScript targets."
#end
