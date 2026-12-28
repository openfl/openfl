package;

import openfl.media.Sound;
import openfl.Lib;
import openfl.errors.TypeError;
import openfl.errors.Error;
import openfl.errors.ArgumentError;
import openfl.display.Loader;
import openfl.net.URLRequest;
import openfl.net.URLRequestDefaults;
import utest.Assert;
import utest.Test;

class URLRequestTest extends Test
{
	public function test_contentType()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		var exists = urlRequest.contentType;

		Assert.isNull(exists);
	}

	public function test_data()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		var exists = urlRequest.data;

		Assert.isNull(exists);
	}

	public function test_method()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		var exists = urlRequest.method;

		Assert.notNull(exists);
	}

	public function test_requestHeaders()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		var exists = urlRequest.requestHeaders;

		Assert.notNull(exists);
	}

	public function test_url()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		var exists = urlRequest.url;

		Assert.isNull(exists);
	}

	public function test_userAgent()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		var defaultValue = urlRequest.userAgent;

		#if flash
		Assert.notNull(defaultValue);
		Assert.isTrue(defaultValue.length > 0);
		#else
		Assert.isNull(defaultValue);
		#end
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var urlRequest = new URLRequest();
		Assert.notNull(urlRequest);
	}

	// Expected values of the tests below are what Adobe AIR 32 gives

	private function errorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	public function test_idleTimeout()
	{
		Assert.equals(0, URLRequestDefaults.idleTimeout);
		var request = new URLRequest();
		Assert.equals(0, request.idleTimeout);
		request.idleTimeout = 1.5;
		Assert.equals(1.5, request.idleTimeout);
		request.idleTimeout = 0;
		Assert.equals(0, request.idleTimeout);

		URLRequestDefaults.idleTimeout = 500;
		request = new URLRequest();
		URLRequestDefaults.idleTimeout = 0;
		Assert.equals(500, request.idleTimeout);
	}

	public function test_digest()
	{
		var request = new URLRequest();
		Assert.isNull(request.digest);
		request.digest = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789ABCDEF";
		Assert.equals("0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF", request.digest);
		request.digest = null;
		Assert.isNull(request.digest);
	}

	public function test_digest_invalid()
	{
		var valid = "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF";
		var request = new URLRequest();
		request.digest = valid;
		for (digest in ["", "0123", valid.substr(1), "0" + valid, "G" + valid.substr(1), valid.substr(1) + "g", valid.substr(1) + "\n", valid + "\n"])
		{
			Assert.equals(2034, errorID(function() request.digest = digest), digest);
		}
		Assert.raises(function() request.digest = "", ArgumentError);
		Assert.equals(valid, request.digest);
	}

	public function test_digest_not_supported()
	{
		var request = new URLRequest("none.bin");
		request.digest = "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF";
		Assert.equals(2042, errorID(function() new Loader().load(request)));
		Assert.equals(2042, errorID(function() new Sound().load(request)));
		#if !flash // Haxe's sendToURL() goes through a URLLoader there
		Assert.equals(2042, errorID(function() Lib.sendToURL(request)));
		#end
	}

	public function test_load_without_digest()
	{
		// the digest is looked at before the address
		var request = new URLRequest();
		Assert.equals(2007, errorID(function() new Loader().load(request)));
		request.digest = "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF";
		Assert.equals(2042, errorID(function() new Loader().load(request)));
	}

	public function test_useRedirectedURL()
	{
		var request = new URLRequest("a");
		request.useRedirectedURL(null);
		Assert.equals("a", request.url);
		Assert.equals(2037, errorID(function() request.useRedirectedURL(new URLRequest("b"))));
		Assert.equals("a", request.url);
		Assert.equals(2007, errorID(function() new URLRequest().useRedirectedURL(null)));
		Assert.equals(2007, errorID(function() new URLRequest().useRedirectedURL(new URLRequest("b"))));
		Assert.raises(function() new URLRequest().useRedirectedURL(null), TypeError);
	}
}
