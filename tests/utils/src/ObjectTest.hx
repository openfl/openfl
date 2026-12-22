package;

import openfl.utils.Object;
import utest.Assert;
import utest.Test;

class ObjectTest extends Test
{
	public function test_number_as_index()
	{
		var array:Object = ["a", "b"];
		Assert.equals("b", (array[1] : String));
		array[2] = "c";
		Assert.equals("c", (array[2] : String));
		Assert.equals("a,b,c", (array : Array<Dynamic>).join(","));

		var none:Object = null;
		Assert.isNull(none[0]);
	}

	public function test_number_as_property()
	{
		var object:Object = {};
		Assert.isNull(object[0]);
		object[0] = "a";
		object[12] = 5;
		object[-1] = "c";
		Assert.equals("a", (object[0] : String));
		Assert.equals("a", (object["0"] : String));
		Assert.equals(5, (object[12] : Int));
		Assert.equals(5, (object["12"] : Int));
		Assert.equals("c", (object["-1"] : String));
		object["7"] = "d";
		Assert.equals("d", (object[7] : String));

		var names = Reflect.fields(object);
		names.sort(Reflect.compare);
		Assert.equals("-1,0,12,7", names.join(","));
	}
}
