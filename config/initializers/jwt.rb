# Configure ruby-jwt to enforce strong HMAC keys (minimum 32 bytes for HS256)
JWT.configuration.decode.enforce_hmac_key_length = true
