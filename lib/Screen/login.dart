import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/widgets/sidebar.dart';

class Login extends StatefulWidget {
  const Login({super.key});

@override
  State<Login> createState() => LoginState();
}

class LoginState extends State<Login> {
  late TextEditingController email;
  late TextEditingController password;

  @override
  void initState() {
    super.initState();
    email = TextEditingController();
    password = TextEditingController();
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {

    final isMobile = ResponsiveBreakpoints.of(context).isMobile;


     return Scaffold(
      backgroundColor: Color(0xffF799BB),
      body:  SafeArea(
        child : 
        SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor = isMobile 
                  ? 1.0  
                  : (availableWidth / 1200).clamp(0.75, 1.0);
              
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: isMobile ? availableWidth * 0.9 : 400 * scaleFactor,
                      padding: EdgeInsets.all(20 * scaleFactor),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10 * scaleFactor),
                      ),
                      child: Column(
                        children: [
                          Text('Hello!',
                            style: TextStyle(
                            fontSize: isMobile? 24 : 24 * scaleFactor,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),),

                          SizedBox(height: 10,),
                          Text('Login To Enter!',
                            style: TextStyle(
                            fontSize: isMobile? 16 : 16 * scaleFactor,
                            color: Colors.black,
                          ),),

                          SizedBox(height: 20,),
                           TextFormField(
                            controller: email,
                            decoration: InputDecoration(
                              prefixIcon: email.text.isEmpty
                                  ? Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 12),
                                      child: FaIcon(
                                        FontAwesomeIcons.envelope,
                                        size: isMobile ? 16 : 16 * scaleFactor,
                                        color: Color(0xffCBC5CF),
                                      ),
                                    )
                                  : null,

                              prefixIconConstraints: BoxConstraints(
                                minWidth: 40,
                                minHeight: 20,
                              ),

                              hintText: 'Email',
                              hintStyle: TextStyle(
                                fontSize: isMobile ? 14 : 14 * scaleFactor,
                                color: Color(0xffCBC5CF),
                              ),

                              filled: true,
                              fillColor: Color(0xffEFE8F3),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),

                          SizedBox(height: 20 * scaleFactor),

                          TextFormField(
                            controller: password,
                            decoration: InputDecoration(
                              prefixIcon: password.text.isEmpty
                                  ? Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 12),
                                      child: FaIcon(
                                        FontAwesomeIcons.key,
                                        size: isMobile ? 16 : 16 * scaleFactor,
                                        color: Color(0xffCBC5CF),
                                      ),
                                    )
                                  : null,

                              prefixIconConstraints: BoxConstraints(
                                minWidth: 40,
                                minHeight: 20,
                              ),

                              hintText: 'Password',
                              hintStyle: TextStyle(
                                fontSize: isMobile ? 14 : 14 * scaleFactor,
                                color: Color(0xffCBC5CF),
                              ),

                              filled: true,
                              fillColor: Color(0xffEFE8F3),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          SizedBox(height: 30 * scaleFactor),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => Sidebar()),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xffF799BB),
                              padding: EdgeInsets.symmetric(
                                vertical: 15 * scaleFactor,
                                horizontal: 50 * scaleFactor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20 * scaleFactor),
                              ),
                            ),
                            child: Text(
                              'Login',
                              style: TextStyle(
                                fontSize: isMobile? 16 : 16 * scaleFactor,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          ),
                          
                          SizedBox(height: 20 ),

                          Text('Forgot Password?',
                            style: TextStyle(
                            fontSize: isMobile? 12 : 12 * scaleFactor,
                            color: Colors.black,
                          ),),

                          SizedBox(height: 30,),

                          Padding(padding:EdgeInsets.symmetric(horizontal: 20),
                          child: Divider(
                            color: Colors.grey,
                            thickness: 1,
                          )
                          ),

                          SizedBox(height: 30,),
                          Text('Request manager account',
                            style: TextStyle(
                            fontSize: isMobile? 14 : 14 * scaleFactor,
                            color: Colors.black,
                          ),), 

                          SizedBox(height: 10,),

                          SizedBox(
                            width: double.infinity,
                            child:ElevatedButton(
                            onPressed: () {
                              Sidebar();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xffF799BB),
                              padding: EdgeInsets.symmetric(
                                vertical: 15 * scaleFactor,
                                horizontal: 50 * scaleFactor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20 * scaleFactor),
                              ),
                            ),
                            child: Text(
                              'Request Account',
                              style: TextStyle(
                                fontSize: isMobile? 16 : 16 * scaleFactor,
                                color: Colors.white,
                              ),
                            ),
                          ),
                            )
                          


                        ],
                      ),
                    )
                    )
                 
                  
                   
                     
                  
                 

                ]
              );
            }
          )
        )
      )

    );
      
        
  }


}
 
 