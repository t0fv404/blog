vmp 1.09 最强保护，也就是多加了解密算法，栈混淆

00401088 | E9 E9B10200              | jmp vmtest.vmp.42C276                   | 跳转到vmp实际位置
 
0042C276 | 68 69C14200              | push vmtest.vmp.42C169                  | 压入key1
0042C27B | E9 67F1FFFF              | jmp vmtest.vmp.42B3E7                   | 跳转到vmp引擎

虚拟引擎：
0042B3E7 | 9C                       | pushfd                                  | 压入zflags
0042B3E8 | 60                       | pushad                                  | 压入寄存器
0042B3E9 | 68 00000000              | push 0                                  | 压入key2，key2=0
0042B3EE | 8B7424 28                | mov esi,dword ptr ss:[esp+28]           | esi=key1
0042B3F2 | BF 00B04200              | mov edi,vmtest.vmp.42B000               | VM_Context
0042B3F7 | FC                       | cld                                     | 调整lodsb指向的方向
0042B3F8 | 89F3                     | mov ebx,esi                             | ebx=esi=key1
0042B3FA | 033424                   | add esi,dword ptr ss:[esp]              | esi=key1+key2=字节码位置
0042B3FD | AC                       | lodsb                                   | 读取字节码到al，并且esi+1
0042B3FE | 00D8                     | add al,bl                               | 解密字节码（比如我们第一个字节码是27,更新后为A1）
0042B400 | 04 E1                    | add al,E1                               | |
0042B402 | 34 FE                    | xor al,FE                               | |
0042B404 | C0C0 03                  | rol al,3                                | |
0042B407 | 04 2B                    | add al,2B                               | |
0042B409 | 00C3                     | add bl,al                               | 解密完毕，更新密钥
0042B40B | 0FB6C0                   | movzx eax,al                            | 扩展到eax
0042B40E | 8D0C85 AFB44200          | lea ecx,dword ptr ds:[eax*4+42B4AF]     | 计算目标handler位置
0042B415 | FF21                     | jmp dword ptr ds:[ecx]                  | 跳转目标handler

第一个handler:
0042B19B | 0FB606            | movzx eax,byte ptr ds:[esi]             | 读取下一个字节码
0042B19E | 00D8              | add al,bl                               | 一堆解密
0042B1A0 | 83C6 01           | add esi,1                               |
0042B1A3 | FEC8              | dec al                                  |
0042B1A5 | F6D0              | not al                                  |
0042B1A7 | C0C8 04           | ror al,4                                |
0042B1AA | FEC8              | dec al                                  |
0042B1AC | 00C3              | add bl,al                               | 结束，更新解密key
0042B1AE | 8F0487            | pop dword ptr ds:[edi+eax*4]            | edi[eax*4]
0042B1B1 | E9 47020000       | jmp vmtest.vmp.42B3FD                   | 跳回虚拟引擎
这里本质就是初始化，把相应的寄存器弹到对应位置，接下来会一步一步把栈上的东西弹到相应位置

解码循环：伪码地址-跳转表
            |       |
             Handler

edi=VM_Context
esi=VM_eip

vmp0：handler表
vmp1：上下文位置

vmp2.13.8
主要变化：代码膨胀，存放方式变为x80386栈
主要加密一个MessageBox的调用，这里是简单虚拟化，所以许多混淆没有

进入vm
004010BA | E9 09CA0200       | jmp vmtest.vmp.42DAC8                   | 入口

0042DAC8 | E9 00000000       | jmp vmtest.vmp.42DACD                   |
0042DACD | E9 00000000       | jmp vmtest.vmp.42DAD2                   |
0042DAD2 | 68 B76A7692       | push 92766AB7                           | 压入指令流解密key1
0042DAD7 | E8 00000000       | call vmtest.vmp.42DADC                  |
0042DADC | C70424 E5852550   | mov dword ptr ss:[esp],502585E5         | 压入解密key2
0042DAE3 | 9C                | pushfd                                  | 
0042DAE4 | 883424            | mov byte ptr ss:[esp],dh                | 
0042DAE7 | 9C                | pushfd                                  | 
0042DAE8 | 66:894C24 04      | mov word ptr ss:[esp+4],cx              |
0042DAED | 8D6424 08         | lea esp,dword ptr ss:[esp+8]            | 删除堆栈回到原本的压入两个key的时候
0042DAF1 | E9 0FD6FFFF       | jmp vmtest.vmp.42B105                   |

0042B105 | E8 C3230000       | call vmtest.vmp.42D4CD                  |

0042D4CD | E9 0BE5FFFF       | jmp vmtest.vmp.42B9DD                   |

0042B9DD | 66:893C24         | mov word ptr ss:[esp],di                |
0042B9E1 | F3:9C             | pushfd                                  | 存放zflags
0042B9E3 | 8F0424            | pop dword ptr ss:[esp]                  |
0042B9E6 | E8 13F9FFFF       | call vmtest.vmp.42B2FE                  |

0042B2FE | 891424            | mov dword ptr ss:[esp],edx              | 
0042B301 | 60                | pushad                                  | add esp， 8*4
0042B302 | 54                | push esp                                |
0042B303 | 897C24 20         | mov dword ptr ss:[esp+20],edi           | 存放edi
0042B307 | 884C24 10         | mov byte ptr ss:[esp+10],cl             | 
0042B30B | 894C24 1C         | mov dword ptr ss:[esp+1C],ecx           | 存放ecx
0042B30F | 60                | pushad                                  | add esp， 8*4
0042B310 | 8D6424 3C         | lea esp,dword ptr ss:[esp+3C]           | 删除堆栈至ecx
0042B314 | 0F88 2B170000     | js vmtest.vmp.42CA45                    |
0042B31A | 60                | pushad                                  |
0042B31B | C64424 0C 11      | mov byte ptr ss:[esp+C],11              |
0042B320 | 895C24 1C         | mov dword ptr ss:[esp+1C],ebx           | 保存ebx
0042B324 | E9 BE0B0000       | jmp vmtest.vmp.42BEE7                   |

0019FE70  00265000  ebx
0019FE74  00000000  ecx
0019FE78  0019FED8  edi
0019FE7C  02270E40  edx
0019FE80  00000202  zflags
0019FE84  502585E5  key2
0019FE88  92766AB7  key1

0042BEE7 | FF7424 04         | push dword ptr ss:[esp+4]               |
0042BEEB | 50                | push eax                                |
0042BEEC | 894424 20         | mov dword ptr ss:[esp+20],eax           | 存放eax
0042BEF0 | E8 98FCFFFF       | call vmtest.vmp.42BB8D                  |

0042BB8D | E8 71010000       | call vmtest.vmp.42BD03                  |

0042BD03 | 895C24 24         | mov dword ptr ss:[esp+24],ebx           | 有一次存放ebx
0042BD07 | 9C                | pushfd                                  |
0042BD08 | FF3424            | push dword ptr ss:[esp]                 |
0042BD0B | 896C24 28         | mov dword ptr ss:[esp+28],ebp           | 存放ebp
0042BD0F | 68 95B2D12A       | push 2AD1B295                           | 
0042BD14 | 897424 28         | mov dword ptr ss:[esp+28],esi           | 存放esi
0042BD18 | 5E                | pop esi                                 |
0042BD19 | 66:0FBEF2         | movsx si,dl                             |
0042BD1D | 66:0FBEF3         | movsx si,bl                             |
0042BD21 | FF35 CA104000     | push dword ptr ds:[4010CA]              | reloc
0042BD27 | 8F4424 20         | pop dword ptr ss:[esp+20]               |
0042BD2B | 66:0FB6F3         | movzx si,bl                             |
0042BD2F | E8 C4110000       | call vmtest.vmp.42CEF8                  |

0042CEF8 | C74424 20 0000000 | mov dword ptr ss:[esp+20],0             |
0042CF00 | 9C                | pushfd                                  |
0042CF01 | 8B7424 54         | mov esi,dword ptr ss:[esp+54]           |
0042CF05 | 60                | pushad                                  |
0042CF06 | 8D6424 44         | lea esp,dword ptr ss:[esp+44]           | 删除栈
0042CF0A | E9 D3010000       | jmp vmtest.vmp.42D0E2                   | 保存结束

0019FE58  00000000  
0019FE5C  00000000  
0019FE60  0019FE8C  esi
0019FE64  0019FED8  ebp
0019FE68  00265000  ebx
0019FE6C  CCCCCCCC  待定
0019FE70  00265000  ebx
0019FE74  00000000  
0019FE78  0019FED8  
0019FE7C  02270E40  
0019FE80  00000202  
0019FE84  502585E5  
0019FE88  92766AB7  

0042D0E2 | 66:0FBAEF 05      | bts di,5                                |
0042D0E7 | 31C7              | xor edi,eax                             |
0042D0E9 | 66:89C5           | mov bp,ax                               |
0042D0EC | 66:FFCD           | dec bp                                  |
0042D0EF | 81C6 499DE492     | add esi,92E49D49                        | 指令执行esi==key1,加上92E49D49
0042D0F5 | 66:F7D5           | not bp                                  |
0042D0F8 | 0FCE              | bswap esi                               | 解密
0042D0FA | E9 C2E7FFFF       | jmp vmtest.vmp.42B8C1                   |

0042B8C1 | 9C                | pushfd                                  |
0042B8C2 | C1CE 1D           | ror esi,1D                              | 第三次解密esi
0042B8C5 | 80CF C8           | or bh,C8                                |
0042B8C8 | 0FBDEB            | bsr ebp,ebx                             |
0042B8CB | 81D7 5D16AC28     | adc edi,28AC165D                        |
0042B8D1 | 80FA 15           | cmp dl,15                               |
0042B8D4 | 8D6C24 04         | lea ebp,dword ptr ss:[esp+4]            |
0042B8D8 | 66:0FA4DF 05      | shld di,bx,5                            |
0042B8DD | 66:0FC1CF         | xadd di,cx                              |
0042B8E1 | 81EC BC000000     | sub esp,BC                              |
0042B8E7 | 66:31D3           | xor bx,dx                               |
0042B8EA | 89E7              | mov edi,esp                             |
0042B8EC | 08D9              | or cl,bl                                |
0042B8EE | 66:C1F9 0E        | sar cx,E                                |
0042B8F2 | F9                | stc                                     |
0042B8F3 | FECF              | dec bh                                  |
0042B8F5 | 89F3              | mov ebx,esi                             | 此时esi==0042D928，ebx=esi
0042B8F7 | 0FB6CB            | movzx ecx,bl                            |
0042B8FA | 0375 00           | add esi,dword ptr ss:[ebp]              | 加上vm的重定位，此时ebp指向0019FE58
0042B8FD | 66:0FBECB         | movsx cx,bl                             |
0042B901 | 66:0FBBF9         | btc cx,di                               |
0042B905 | 88E0              | mov al,ah                               |
0042B907 | 8A06              | mov al,byte ptr ds:[esi]                | 取操作指令
0042B909 | F8                | clc                                     |
0042B90A | 28D8              | sub al,bl                               | 解密操作码
0042B90C | FEC1              | inc cl                                  |
0042B90E | 54                | push esp                                |
0042B90F | 60                | pushad                                  |
0042B910 | E8 E0080000       | call vmtest.vmp.42C1F5                  |

ebp -> 0019FE58  00000000  
0019FE5C  00000000  
0019FE60  0019FE8C  esi
0019FE64  0019FED8  ebp
0019FE68  00265000  ebx
0019FE6C  CCCCCCCC  待定
0019FE70  00265000  ebx
0019FE74  00000000  
0019FE78  0019FED8  
0019FE7C  02270E40  
0019FE80  00000202  
0019FE84  502585E5  
0019FE88  92766AB7 

0042C1F5 | F6D0              | not al                                  | 第二次解密操作码
0042C1F7 | FEC5              | inc ch                                  |
0042C1F9 | 66:0FC9           | bswap cx                                |
0042C1FC | FEC0              | inc al                                  | 第三次解密操作码
0042C1FE | 81D1 1ED66FBE     | adc ecx,BE6FD61E                        |
0042C204 | 0FC9              | bswap ecx                               |
0042C206 | 66:F7D9           | neg cx                                  |
0042C209 | F6D0              | not al                                  | 第四次解密操作码
0042C20B | E9 32F6FFFF       | jmp vmtest.vmp.42B842                   |

0042B842 | D3D9              | rcr ecx,cl                              |
0042B844 | 80F5 AA           | xor ch,AA                               |
0042B847 | 28C3              | sub bl,al                               | 更新key
0042B849 | 66:81E9 CFF1      | sub cx,F1CF                             |
0042B84E | 0FB6C0            | movzx eax,al                            |
0042B851 | 66:0FBAE3 02      | bt bx,2                                 |
0042B856 | FEC1              | inc cl                                  |
0042B858 | D3C1              | rol ecx,cl                              |
0042B85A | 8B0C85 03D54200   | mov ecx,dword ptr ds:[eax*4+42D503]     | 加密后的handler表
0042B861 | 66:0FA3EF         | bt di,bp                                |
0042B865 | 85C6              | test esi,eax                            |
0042B867 | F8                | clc                                     |
0042B868 | E9 BC060000       | jmp vmtest.vmp.42BF29                   |

0042BF29 | 81E9 8D2AEF7E     | sub ecx,7EEF2A8D                        | 解密handler
0042BF2F | 9C                | pushfd                                  |
0042BF30 | 81C1 00000000     | add ecx,0                               | 解密第一个handler为0042C9BC
0042BF36 | E9 C9FCFFFF       | jmp vmtest.vmp.42BC04                   |

vmeip=esi

0042BC04 | E9 7FF7FFFF       | jmp vmtest.vmp.42B388                   |

0042B388 | 9C                | pushfd                                  |
0042B389 | 9C                | pushfd                                  |
0042B38A | 8D76 01           | lea esi,dword ptr ds:[esi+1]            | vmEIP++
0042B38D | 883C24            | mov byte ptr ss:[esp],bh                |
0042B390 | 894C24 30         | mov dword ptr ss:[esp+30],ecx           |
0042B394 | 53                | push ebx                                |
0042B395 | 885424 04         | mov byte ptr ss:[esp+4],dl              |
0042B399 | 9C                | pushfd                                  |
0042B39A | 9C                | pushfd                                  |
0042B39B | FF7424 3C         | push dword ptr ss:[esp+3C]              | Handler
0042B39F | C2 4000           | ret 40                                  | 跳转到Handler

0042C9BC | 9C                | pushfd                                  |
0042C9BD | 9C                | pushfd                                  |
0042C9BE | 8A06              | mov al,byte ptr ds:[esi]                | 读取字节码
0042C9C0 | 60                | pushad                                  |
0042C9C1 | 30D8              | xor al,bl                               |
0042C9C3 | 66:0FADC2         | shrd dx,ax,cl                           |
0042C9C7 | 80CA B4           | or dl,B4                                |
0042C9CA | 66:01F2           | add dx,si                               |
0042C9CD | 04 1F             | add al,1F                               |
0042C9CF | 66:0FABF2         | bts dx,si                               |
0042C9D3 | 0FBED3            | movsx edx,bl                            |
0042C9D6 | C0C8 05           | ror al,5                                |
0042C9D9 | F9                | stc                                     |
0042C9DA | 66:0FACD2 0F      | shrd dx,dx,F                            |
0042C9DF | 8D9424 42D55323   | lea edx,dword ptr ss:[esp+2353D542]     |
0042C9E6 | 8D1485 C73969C0   | lea edx,dword ptr ds:[eax*4-3F96C639]   |
0042C9ED | F6D8              | neg al                                  |
0042C9EF | C0D2 04           | rcl dl,4                                |
0042C9F2 | 30C3              | xor bl,al                               | 更新key
0042C9F4 | D2C2              | rol dl,cl                               |
0042C9F6 | FEC6              | inc dh                                  |
0042C9F8 | 66:0FBAFA 01      | btc dx,1                                |
0042C9FD | D2EE              | shr dh,cl                               |
0042C9FF | 8B55 00           | mov edx,dword ptr ss:[ebp]              |
0042CA02 | C60424 4D         | mov byte ptr ss:[esp],4D                |
0042CA06 | F9                | stc                                     |
0042CA07 | 66:39D0           | cmp ax,dx                               |
0042CA0A | F9                | stc                                     |
0042CA0B | 83C6 01           | add esi,1                               |
0042CA0E | E9 5C010000       | jmp vmtest.vmp.42CB6F                   |

后续经过几个跳转又回到ret块

