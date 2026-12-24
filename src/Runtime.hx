package;

#if cpp
typedef Runtime = backend.native.Runtime;
#elseif js
typedef Runtime = backend.web.Runtime;
#else
    #error "Runtime supports only C++ and JavaScript targets."
#end
