# LEB128 encoding/decoding for WebAssembly binary format

export encode_uleb128, decode_uleb128, encode_sleb128, decode_sleb128
export encode_u32, decode_u32, encode_s32, decode_s32
export encode_u64, decode_u64, encode_s64, decode_s64

"""
    encode_uleb128(value::Unsigned) -> Vector{UInt8}

Encode an unsigned integer in LEB128 format.
"""
function encode_uleb128(value::Unsigned)
    bytes = UInt8[]
    while true
        byte = value & 0x7f
        value >>= 7
        if value != 0
            byte |= 0x80
        end
        push!(bytes, UInt8(byte))
        if value == 0
            break
        end
    end
    return bytes
end

"""
    decode_uleb128(io::IO) -> Tuple{UInt64, Int}

Decode an unsigned LEB128 value from an IO stream.
Returns (value, bytes_read).
"""
function decode_uleb128(io::IO)
    result = UInt64(0)
    shift = 0
    bytes_read = 0

    while true
        byte = read(io, UInt8)
        bytes_read += 1

        result |= UInt64(byte & 0x7f) << shift
        shift += 7

        if (byte & 0x80) == 0
            break
        end

        if shift >= 70  # Prevent infinite loop
            error("LEB128 value too long")
        end
    end

    return (result, bytes_read)
end

"""
    encode_sleb128(value::Signed) -> Vector{UInt8}

Encode a signed integer in LEB128 format.
"""
function encode_sleb128(value::Signed)
    bytes = UInt8[]
    more = true

    while more
        byte = value & 0x7f
        value >>= 7

        # Check if we need more bytes
        if (value == 0 && (byte & 0x40) == 0) || (value == -1 && (byte & 0x40) != 0)
            more = false
        else
            byte |= 0x80
        end

        push!(bytes, UInt8(byte))
    end

    return bytes
end

"""
    decode_sleb128(io::IO) -> Tuple{Int64, Int}

Decode a signed LEB128 value from an IO stream.
Returns (value, bytes_read).
"""
function decode_sleb128(io::IO)
    result = Int64(0)
    shift = 0
    bytes_read = 0
    byte = UInt8(0)

    while true
        byte = read(io, UInt8)
        bytes_read += 1

        result |= Int64(byte & 0x7f) << shift
        shift += 7

        if (byte & 0x80) == 0
            break
        end

        if shift >= 70  # Prevent infinite loop
            error("LEB128 value too long")
        end
    end

    # Sign extend if necessary
    if shift < 64 && (byte & 0x40) != 0
        result |= -(Int64(1) << shift)
    end

    return (result, bytes_read)
end

# Convenience functions for common sizes
encode_u32(value::UInt32) = encode_uleb128(value)
decode_u32(io::IO) = decode_uleb128(io)

encode_s32(value::Int32) = encode_sleb128(value)
decode_s32(io::IO) = decode_sleb128(io)

encode_u64(value::UInt64) = encode_uleb128(value)
decode_u64(io::IO) = decode_uleb128(io)

encode_s64(value::Int64) = encode_sleb128(value)
decode_s64(io::IO) = decode_sleb128(io)
