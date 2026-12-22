package openfl.net;

#if !flash
import openfl.errors.TypeError;
import openfl.utils._internal.AMFWriter;

/**
	The DynamicPropertyOutput class is what
	`IDynamicPropertyWriter.writeDynamicProperties()` is given to write the
	dynamic properties of an object with.

	A DynamicPropertyOutput object writes only until
	`writeDynamicProperties()` returns. A program does not create one.
**/
@:noCompletion
class DynamicPropertyOutput implements IDynamicPropertyOutput
{
	@:noCompletion private var __writer:AMFWriter;

	@:allow(openfl.utils._internal.AMFWriter)
	@:noCompletion private function new(writer:AMFWriter)
	{
		__writer = writer;
	}

	/**
		Adds a dynamic property to the object that is written.

		@param name  The name of the property, which need not be one that the
					 object has.
		@param value The value to write for it.
		@throws TypeError The name is null.
	**/
	public function writeDynamicProperty(name:String, value:Dynamic):Void
	{
		if (name == null) throw new TypeError("Error #2007: Parameter name must be non-null.", 2007);
		if (__writer != null) __writer.writeDynamicProperty(name, value);
	}
}
#else
@:noCompletion typedef DynamicPropertyOutput = flash.net.DynamicPropertyOutput;
#end
