SYS_EXIT equ 60
SYS_READ equ 0
SYS_WRITE equ 1
STDIN_FILENO equ 0
STDOUT_FILENO equ 1
NULL equ 0
LF equ 0xA
EXIT_SUCCESS equ 0
NUM_BUFFER_LEN equ 21

global _start

section .rodata
	enterNumStr db "Enter number: ", NULL
	enterOperatorStr db "Enter operator (+, -, *, /) : ", NULL
	enterAnotherNumStr db "Enter number 2: ", NULL
	invalidOpStr db "Invalid operation!", LF, NULL
	cantDivideByZeroStr db "Can't divide by zero!", LF, NULL
	resultStr db "Result: ", NULL

section .text
	; strlen(char* str)
	strlen:
		; prologue
		push rbp
		mov rbp, rsp
		; check for nullptr
		mov rax, rdi
		cmp rdi, NULL
		je strlen_end
	strlen_count: ; search for null terminator
		cmp BYTE [rdi], NULL
		je strlen_end
		inc rdi ; inc ptr
		jmp strlen_count
	strlen_end:
		sub rdi, rax ; len difference
		mov rax, rdi
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	; write(int fd, const char *str, size_t len)
	write:
		;prologue
		push rbp
		mov rbp, rsp
		;syscall
		mov rax, SYS_WRITE
		syscall
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	; read(read fd, char *str, size_t len)
	read:
		;prologue
		push rbp
		mov rbp, rsp
		;syscall	
		mov rax, SYS_READ
		syscall	
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	; puts(str)
	puts:
		; prologue
		push rbp
		mov rbp, rsp
		push rdi
		; determine length
		call strlen
		; output
		mov rdi, STDOUT_FILENO
		pop rsi
		mov rdx, rax
		call write
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	; putc(char)
	putc:
		; prologue
		push rbp
		mov rbp, rsp
		; output
		dec rsp
		mov rsi, rsp
		mov BYTE [rsi], dil
		mov rdi, STDOUT_FILENO
		mov rdx, 1
		call write
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	; gets(char *str, size_t len)
	gets:
		; prologue
		push rbp
		mov rbp, rsp
		sub rsp, 1
		push r12
		push r13
		mov r12, rdi
		mov r13, rsi
	gets_loop:
		; call read
		mov rdi, STDIN_FILENO
		lea rsi, [rbp - 1]
		mov rdx, 1
		call read
		; check for line end
		cmp BYTE [rbp - 1], LF
		je gets_end
		; check if buffer is full
		cmp r13, 0
		jle gets_loop
		; decr length, store character, incr char pointer, repeat
		dec r13
		mov al, BYTE [rbp - 1]
		mov BYTE [r12], al
		inc r12
		jmp gets_loop
	gets_end:
		; epilogue
		inc rsp
		pop r13
		pop r12
		pop rbp
		ret
	exit:
		mov rax, SYS_EXIT
		syscall

	; char getc()
	getc_and_clear_stdin:
		; prologue
		push rbp
		mov rbp, rsp
		dec rsp
		; call read
		mov BYTE [rbp - 1], LF ; gets will not load LF so if input is empty, assume that LF is returned
		lea rdi, BYTE [rbp - 1]
		mov rsi, 1
		call gets
		xor rax, rax
		mov al, BYTE [rbp - 1]
		; epilogue
		mov rsp, rbp
		pop rbp
		ret


	; memset(void*, char ch, size_t count)
	memset:
		; prologue (actually not required here)
		push rbp
		mov rbp, rsp
	memset_loop:
		cmp rdx, 0
		jle memset_end
		mov BYTE [rdi], sil
		inc rdi
		dec rdx
		jmp memset_loop
	memset_end:
		pop rbp
		ret
	
	; isdigit(char ch)
	isdigit:
		;prologue
		push rbp
		mov rbp, rsp
		; check if number is in range 0x30 to 0x39
		cmp dil, '0'
		jl isdigit_false
		cmp dil, '9'
		jg isdigit_false
		mov rax, 1
		jmp isdigit_end
	isdigit_false:
		mov rax, 0
	isdigit_end:
		mov rsp, rbp
		pop rbp
		ret

	; swap_bytes (char *buffer, size_t len)
	swap_bytes:
		; prologue
		push rbp
		mov rbp, rsp
		cmp rsi, 1
		jle swap_byte_end
		dec rsi
		mov r9, rsi
	swap_bytes_loop:
		; right side
		mov r8, rdi
		add r8, rsi
		mov al, BYTE [r8]
		; left side
		mov r10, rdi
		sub r10, r9
		add r10, rsi
		mov cl, BYTE [r10]
		mov BYTE [r8], cl
		mov BYTE [r10], al
		cmp rsi, 4
		jl swap_byte_end
		sub rsi, 2
		jmp swap_bytes_loop
	swap_byte_end:
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	; lltostr(char* buffer, size_t buffer_size, size_t number)
	lltostr:
		; epilogue
		push rbp
		mov rbp, rsp
		; check buffer_size
		cmp rsi, 0
		jle lttostr_end
		; prepare values
		mov rax, rdx
		xor rdx, rdx
		mov rcx, 10
		mov r8, rsi
		mov r9, rdi
		; check if number is negative
		cmp rax, 0
		jg lttostr_convert_checks
		cmp rax, 0
		jne lttostr_convert_add_minus
		mov BYTE [rdi], '0'
		jmp lttostr_end
	lttostr_convert_add_minus
		; add minus sign
		mov BYTE [rdi], '-'
		; update ptr and counter to account for '-' sign
		inc rdi
		inc r9
		dec rsi
		dec r8
		; convert to positive for simplicity
		imul rax, -1
	lttostr_convert_checks:
		cmp rax, 0
		jle lttostr_swap_bytes 
		cmp rsi, 0
		jle lttostr_swap_bytes
	lttostr_convert:
		div rcx ; remainder is stored in rdx
		add rdx, 0x30 ; convert digit to character
		mov BYTE [rdi], dl
		inc rdi
		dec rsi
		xor rdx, rdx
		jmp lttostr_convert_checks
	lttostr_swap_bytes:
		; conversion is performed in reverse order, we should revert array
		mov rdi, r9
		sub r8, rsi
		mov rsi, r8
		call swap_bytes
	lttostr_end:
		; prologue
		mov rsp, rbp
		pop rbp
		ret

	; atoll(char*)
	atoll:
		; prologue
		push rbp
		mov rbp, rsp
		sub rsp, 8
		push r12
		push r13
		push r14
		; store positive sign
		mov QWORD [rbp - 8], 1
		; calculate len
		mov r12, rdi
		xor r13, r13
		call strlen
		; cmp if len is zero
		mov r14, rax
		cmp r14, 0
		jle atoll_end
		; check for negative numbers
		mov dil, BYTE [r12]
		cmp dil, '-'
		jne atoll_zero_check
		; store negative sign
		mov QWORD [rbp - 8], -1
		dec r14
		; check if there is more input than just negative sign
		cmp r14, 0
		jle atoll_end
		inc r12
	atoll_zero_check:
		mov dil, BYTE [r12]
		cmp dil, '0'
		je atoll_end
	atoll_conversion:
		cmp r14, 0
		jle atoll_end
		; perform conversion
		mov dil, BYTE [r12]
		call isdigit
		cmp rax, 0
		je atoll_end
		; shift value
		imul r13, 10
		; convert character to number 0-9
		mov al, BYTE [r12]
		sub al, '0'
		add r13b, al
		inc r12
		dec r14
		jmp atoll_conversion
	atoll_end:
		; store return value
		mov rax, r13
		; get sign
		mov rdx, QWORD [rbp - 8]
		; multiply with sign
		imul rax, rdx
		; epilogue
		pop r14
		pop r13
		pop r12
		mov rsp, rbp
		pop rbp
		ret

	readll:
		; prologue
		push rbp
		mov rbp, rsp
		; alloc arr to fit long
		sub rsp, (NUM_BUFFER_LEN + 1)
		; clear arr with zeroes
		lea rdi, [rbp - (NUM_BUFFER_LEN + 1)]
		mov rsi, NULL
		mov rdx, (NUM_BUFFER_LEN + 1)
		call memset
		; read
		lea rdi, [rbp - (NUM_BUFFER_LEN + 1)]
		mov rsi, NUM_BUFFER_LEN
		call gets
		; convert to long
		lea rdi, [rbp - (NUM_BUFFER_LEN + 1)]
		call atoll ; will place result in rax
		; epilogue
		mov rsp, rbp
		pop rbp
		ret

	calculate:
		; prologue
		push rbp
		mov rbp, rsp
		; print		
		mov rdi, enterNumStr
		call puts
		; read first number
		call readll
		push rax ; store result
		; print
		mov rdi, enterOperatorStr
		call puts
		; read operator
		call getc_and_clear_stdin
		xor ah, ah
		push ax
		; print
		mov rdi, enterAnotherNumStr
		call puts
		; read second number
		call readll
		pop cx
		pop rdx
		; select op
		cmp cl, '+'
		je calculate_sum
		cmp cl, '-'
		je calculate_sub
		cmp cl, '*'
		je calculate_mul
		cmp cl, '/'
		je calculate_div
		mov rdi, invalidOpStr
		call puts
		jmp calculate_end
	calculate_sum:
		add rdx, rax
		jmp calculate_print
	calculate_sub:
		sub rdx, rax
		jmp calculate_print
	calculate_mul:
		imul rdx, rax
		jmp calculate_print
	calculate_div:
		cmp rax, 0
		jne calculate_div2
		mov rdi, cantDivideByZeroStr
		call puts
		jmp calculate_end
	calculate_div2:
		mov rcx, rax
		mov rax, rdx
		xor rdx, rdx
		idiv rcx
		mov rdx, rax
	calculate_print:
		; prepare buffers
		sub rsp, NUM_BUFFER_LEN + 1
		push r13
		; print result str
		mov r13, rdx
		mov rdi, resultStr
		call puts 
		lea rdi, [rbp - (NUM_BUFFER_LEN + 1)]
		mov rsi, NULL
		mov rdx, NUM_BUFFER_LEN
		call memset
		lea rdi, [rbp - (NUM_BUFFER_LEN + 1)]
		mov rsi, NUM_BUFFER_LEN
		mov rdx, r13
		pop r13
		call lltostr
		lea rdi, [rbp - (NUM_BUFFER_LEN + 1)]
		call puts
		mov rdi, LF
		call putc
	calculate_end:
		mov rsp, rbp
		pop rbp
		ret

	_start:
		call calculate
		jmp _start
		mov rdi, 0
		call exit
		ret
		