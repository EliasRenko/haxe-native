package;

import SDL;

enum abstract LogPriority(Int) from Int to Int {
    var INVALID = -1;
    var TRACE = 0;
    var VERBOSE = 1;
    var DEBUG = 2;
    var INFO = 3;
    var WARN = 4;
    var ERROR = 5;
    var CRITICAL = 6;
}

enum abstract LogCategory(Int) from Int to Int {
    var APP = 0;
    var ASSERT = 2;
    var SYSTEM = 3;
    var AUDIO = 4;
    var VIDEO = 5;
    var RENDERER = 6;
    var INPUT = 7;
    var TEST = 8;
    var RUNTIME = 19;
    var RESOURCES = 20;
    var STATE = 21;
}

class Logger {

    public static var active:Bool = true;
    public static var onMessage:Null<String -> Void>;
    public static var logHistory(get, null):String;

    private static var __logHistory:String = "";

    public static function initialize(?debugMode:Bool = false):Void {
        if (!debugMode) return;

        enablePriorityForCategory(LogCategory.APP, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.ASSERT, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.SYSTEM, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.AUDIO, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.VIDEO, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.RENDERER, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.INPUT, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.TEST, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.RUNTIME, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.RESOURCES, LogPriority.DEBUG);
        enablePriorityForCategory(LogCategory.STATE, LogPriority.DEBUG);
    }

    public static function release():Void {
        resetLogPriorities();
        onMessage = null;
    }

    public static function clearHistory():Void {
        __logHistory = "";
    }

    public static function enablePriorityForCategory(category:Int, priority:Int):Void {
        SDL.setLogPriority(category, cast priority);
    }

    public static function disablePriorityForCategory(category:Int):Void {
        SDL.setLogPriority(category, cast LogPriority.INVALID);
    }

    public static function getLogPriority(category:Int):Int {
        #if cpp
        return SDL.getLogPriority(category);
        #else
        return LogPriority.INVALID;
        #end
    }

    public static function resetLogPriorities():Void {
        SDL.resetLogPriorities();
    }

    public static function logTrace(category:Int, message:String):Void {
        SDL.logTrace(category, message);
        append("TRACE", category, message);
    }

    public static function logVerbose(category:Int, message:String):Void {
        SDL.logVerbose(category, message);
        append("VERBOSE", category, message);
    }

    public static function logDebug(category:Int, message:String):Void {
        SDL.logDebug(category, message);
        append("DEBUG", category, message);
    }

    public static function logInfo(category:Int, message:String):Void {
        SDL.logInfo(category, message);
        append("INFO", category, message);
    }

    public static function logWarn(category:Int, message:String):Void {
        SDL.logWarn(category, message);
        append("WARN", category, message);
    }

    public static function logError(category:Int, message:String):Void {
        SDL.logError(category, message);
        append("ERROR", category, message);
    }

    public static function logCritical(category:Int, message:String):Void {
        SDL.logCritical(category, message);
        append("CRITICAL", category, message);
    }

    private static function append(priority:String, category:Int, message:String):Void {
        if (!active) return;

        var line = "[" + priority + "] [" + getCategoryName(category) + "] " + message;
        __logHistory += line + "\n";
        if (onMessage != null) onMessage(line);
    }

    private static function getCategoryName(category:Int):String {
        switch (category) {
            case LogCategory.APP: return "App";
            case LogCategory.ASSERT: return "Assert";
            case LogCategory.SYSTEM: return "System";
            case LogCategory.AUDIO: return "Audio";
            case LogCategory.VIDEO: return "Video";
            case LogCategory.RENDERER: return "Renderer";
            case LogCategory.INPUT: return "Input";
            case LogCategory.TEST: return "Test";
            case LogCategory.RUNTIME: return "Runtime";
            case LogCategory.RESOURCES: return "Resources";
            case LogCategory.STATE: return "State";
            default: return "Unknown";
        }
    }

    public static function setLogOutputFunction(callback:cpp.Callable<SDL_LogOutputCallback>):Void { 
        SDL.setLogOutputFunction(callback);
    }

    public static function writeLogToDefaultOutput(category:Int, priority:Int, message:cpp.ConstCharStar):Void {
        SDL.writeLogToDefaultOutput(category, priority, message);
    }

    public static function restoreDefaultLogOutputFunction():Void {
        SDL.restoreDefaultLogOutputFunction();
    }

    private static function get_logHistory():String {
        return __logHistory;
    }
}