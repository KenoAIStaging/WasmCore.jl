using Test
using WasmCore

@testset "WasmCore.jl" begin
    @testset "Basic Types" begin
        # Test numeric types
        @test I32 isa NumType
        @test I64 isa NumType
        @test F32 isa NumType
        @test F64 isa NumType

        # Test vector type
        @test V128 isa VecType

        # Test reference types
        @test funcref isa RefType
        @test externref isa RefType
        @test anyref isa RefType
        @test structref isa RefType
        @test WasmCore.arrayref isa RefType

        # Test function types
        ft = FuncType([I32, I32], [I32])
        @test length(ft.params) == 2
        @test length(ft.results) == 1
    end

    @testset "GC Types" begin
        # Test struct type
        st = StructType([
            FieldType(Const, I32),
            FieldType(Var, anyref)
        ])
        @test length(st.fields) == 2
        @test st.fields[1].mut == Const
        @test st.fields[2].mut == Var

        # Test array type
        at = ArrayType(FieldType(Var, I64))
        @test at.elem_type.val_type == I64
        @test at.elem_type.mut == Var
    end

    @testset "LEB128 Encoding" begin
        # Test unsigned LEB128
        @test encode_uleb128(UInt32(0)) == [0x00]
        @test encode_uleb128(UInt32(127)) == [0x7f]
        @test encode_uleb128(UInt32(128)) == [0x80, 0x01]
        @test encode_uleb128(UInt32(16384)) == [0x80, 0x80, 0x01]

        # Test signed LEB128
        @test encode_sleb128(Int32(0)) == [0x00]
        @test encode_sleb128(Int32(-1)) == [0x7f]
        @test encode_sleb128(Int32(127)) == [0xff, 0x00]
        @test encode_sleb128(Int32(-127)) == [0x81, 0x7f]

        # Test round-trip
        io = IOBuffer(encode_uleb128(UInt32(12345)))
        val, _ = decode_uleb128(io)
        @test val == 12345

        io = IOBuffer(encode_sleb128(Int32(-12345)))
        val, _ = decode_sleb128(io)
        @test val == -12345
    end

    @testset "Instruction Builders" begin
        # Test constant instructions
        instr = i32_const(Int32(42))
        @test instr isa ConstInstr
        @test instr.type == I32
        @test instr.value == 42

        # Test local instructions
        instr = local_get(UInt32(0))
        @test instr isa LocalInstr
        @test instr.opcode == WasmCore.OP_LOCAL_GET
        @test instr.local_idx == 0

        # Test arithmetic instructions
        @test i32_add() isa SimpleInstr
        @test i32_sub() isa SimpleInstr
        @test i64_mul() isa SimpleInstr
    end

    @testset "GC Instructions" begin
        # Test struct instructions
        instr = struct_new(UInt32(0))
        @test instr isa StructNewInstr
        @test instr.opcode == WasmCore.GC_STRUCT_NEW

        instr = struct_get(UInt32(0), UInt32(1))
        @test instr isa StructGetInstr
        @test instr.type_idx == 0
        @test instr.field_idx == 1

        # Test array instructions
        instr = array_new(UInt32(1))
        @test instr isa ArrayNewInstr

        instr = array_len()
        @test instr isa ArrayLenInstr

        # Test i31 instructions
        instr = ref_i31()
        @test instr isa RefI31Instr

        instr = i31_get_s()
        @test instr isa I31GetInstr
    end

    @testset "Module Builder" begin
        builder = ModuleBuilder()

        # Add a simple function type
        ft = FuncType([I32, I32], [I32])
        type_idx = add_or_get_type!(builder, ft)
        @test type_idx >= 0

        # Add a memory
        mem_idx = memory(builder, UInt32(1), UInt32(10))
        @test mem_idx >= 0

        # Build module
        mod = build(builder)
        @test mod isa WasmModule
        @test length(mod.types) == 1
        @test length(mod.memories) == 1
    end

    @testset "Complete Module with GC" begin
        builder = ModuleBuilder()

        # Define a struct type
        struct_type = StructType([
            FieldType(Const, I32),  # x coordinate
            FieldType(Const, I32),  # y coordinate
        ])
        struct_idx = add_or_get_type!(builder, struct_type)

        # Define a function that creates a point struct
        # (func (param i32 i32) (result (ref 0))
        #   local.get 0
        #   local.get 1
        #   struct.new 0)
        func_type = FuncType([I32, I32], [RefType(false, ConcreteHeap(Int32(struct_idx)))])
        func_body = [
            local_get(UInt32(0)),
            local_get(UInt32(1)),
            struct_new(UInt32(struct_idx))
        ]
        func_idx = func(builder, func_type, Tuple{UInt32, ValType}[], func_body)

        # Export the function
        export_func(builder, "make_point", UInt32(func_idx))

        # Build and encode
        mod = build(builder)
        @test length(mod.types) >= 1
        @test length(mod.functions) == 1
        @test length(mod.exports) == 1

        # Encode to binary
        bytes = encode_module(mod)
        @test length(bytes) > 8  # At least magic + version
        @test bytes[1:4] == [0x00, 0x61, 0x73, 0x6d]  # WASM magic
        @test bytes[5:8] == [0x01, 0x00, 0x00, 0x00]  # Version 1
    end

    @testset "Array Module" begin
        builder = ModuleBuilder()

        # Define an array type
        array_type = ArrayType(FieldType(Var, I32))
        array_idx = add_or_get_type!(builder, array_type)

        # Function to create and manipulate array
        # (func (param i32 i32) (result i32)
        #   local.get 0    ;; initial value
        #   local.get 1    ;; length
        #   array.new 0    ;; create array
        #   i32.const 0    ;; index
        #   array.get 0    ;; get first element
        # )
        func_type = FuncType([I32, I32], [I32])
        func_body = [
            local_get(UInt32(0)),
            local_get(UInt32(1)),
            array_new(UInt32(array_idx)),
            i32_const(Int32(0)),
            array_get(UInt32(array_idx))
        ]
        func_idx = func(builder, func_type, Tuple{UInt32, ValType}[], func_body)
        export_func(builder, "array_test", UInt32(func_idx))

        mod = build(builder)
        bytes = encode_module(mod)
        @test length(bytes) > 8
    end
end
