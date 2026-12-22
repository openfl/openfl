package openfl.system;

#if !flash
/**
	The JPEGLoaderContext class includes a property for enabling a deblocking
	filter when loading a JPEG image. The deblocking filter improves an image's
	quality at higher compression settings by smoothing neighboring pixels.

	_OpenFL target support:_ The decoders that OpenFL uses have no setting for
	it, so the property holds its value and the image is what the decoder of
	the platform makes of it.

	@see `openfl.display.Loader`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class JPEGLoaderContext extends LoaderContext
{
	/**
		The strength of the deblocking filter: 0.0 turns it off, and 1.0 is
		the full strength.
	**/
	public var deblockingFilter:Float;

	/**
		Creates a new JPEGLoaderContext object with the specified settings.

		@param deblockingFilter  The strength of the deblocking filter.
		@param checkPolicyFile   Specifies whether a check should be made for
								 a URL policy file before loading the object.
		@param applicationDomain The ApplicationDomain object to use for a
								 Loader object.
		@param securityDomain    The SecurityDomain object to use for a Loader
								 object.
	**/
	public function new(deblockingFilter:Float = 0.0, checkPolicyFile:Bool = false, applicationDomain:ApplicationDomain = null,
			securityDomain:SecurityDomain = null)
	{
		super(checkPolicyFile, applicationDomain, securityDomain);

		this.deblockingFilter = deblockingFilter;
	}
}
#else
typedef JPEGLoaderContext = flash.system.JPEGLoaderContext;
#end
