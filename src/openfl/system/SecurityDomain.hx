package openfl.system;

#if !flash
import haxe.crypto.Sha256;
import openfl.Lib;

/**
	The SecurityDomain class represents the current security "sandbox," also
	known as a security domain. By passing an instance of this class to
	`Loader.load()`, you can request that loaded media be placed in a
	particular sandbox.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:UnnecessaryConstructor")
class SecurityDomain
{
	/**
		Gets the current security domain.
	**/
	public static var currentDomain(default, null) = new SecurityDomain();

	/**
		A string that identifies this security domain: 64 hexadecimal digits.

		_OpenFL target support:_ An OpenFL application is one security domain,
		and the string is made from the application's package name, so it stays
		the same from one run to the next.
	**/
	public var domainID(get, never):String;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(SecurityDomain.prototype, "domainID", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_domainID (); }")
		});
	}
	#end

	@:noCompletion private function new() {}

	// Getters & Setters
	@:noCompletion private function get_domainID():String
	{
		var application = Lib.application;
		var packageName = application != null ? application.meta.get("packageName") : null;

		return Sha256.encode(packageName != null ? packageName : "").toUpperCase();
	}
}
#else
typedef SecurityDomain = flash.system.SecurityDomain;
#end
