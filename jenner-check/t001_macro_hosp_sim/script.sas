/*This program attempts to evaluate COVID-19 hospitalization census as a function of cases.*/

**************************************************************************************************************************************************************************
* Macro name:  hosp_sim                                                             
*
* Description:                                                                      
*              This macro simulates number of hospital bed census as a function of daily new cases, 
*              based on a fixed probablity of hospitalization and a random length of hospital stay.                                        
*
* Parameters:                                                                       
*              nSim         : number of simulations  (default=100).                    
*              dMoni        : the monitoring period in days (default=120).              
*              inc          : raw daily new cases (default=200).                        
*              incSF        : a scale factor for daily new cases (default=1.22). E.g., Memphis metro area cases=1.22*Shelby cases
*              pHosp        : probability of hospitalization (default=0.1).             
*              dInf2Hosp    : days from infection to hospitalization (default=14).    
*              alpha & beta : parameters of the Erlang distribution for length of hospital stay, x = beta*RAND('ERLANG',alpha)
*                                                                                   
* Output:                                                                           
*             Sim_hosp_cases : a dataset that contains simulated cases being hospitalized during the monitering period.                      
*             Sim_beds       : a dataset that contains simulated hospital bed census for each day during the monitering period.  
**************************************************************************************************************************************************************************;

%macro hosp_sim(nSim=100, dMoni=120, inc=200, incSF=1.22, pHosp=0.1, dInf2Hosp=14, alpha=2, beta=4);  
options nonotes;
  data sim_hosp_cases;
  	   nSim=&nSim; dMoni=&dMoni; daily_cases=&inc; daily_cases_scaled=&inc * &incSF; pHosp=&pHosp; dInf2Hosp=&dInf2Hosp;
       do SimID = 1 to &nSim;  
		  do SubjectID=1 to &inc * &incSF * (&dMoni+1-&dInf2Hosp); * To keep the probability of hospitalization as specified;
			    Hosp=(uniform(0)<&pHosp); 
				if Hosp=1 then do;                    
                     InfStart=ceil(uniform(0)*(&dMoni+1-&dInf2Hosp)); 
                     HospStart=InfStart+&dInf2Hosp-1;              
                     HospEnd=HospStart+ceil(&beta*rand('ERLANG',&alpha))-1;                   
                     if HospEnd>&dMoni then HospEnd=&dMoni;
                     dHosp=HospEnd-HospStart+1;
                     output;
				end;
		  end;
	   end;
  run;
  data temp; set sim_hosp_cases(keep=SimID HospStart HospEnd);
       do day=1 to &dMoni;
       if HospStart<=day<=HospEnd then do; y=1; output; end;
	   end;
  run;
  proc summary data=temp;
       by SimID; 
       class day; 
       var y;
       output out=temp(where=(_TYPE_=1)) sum=;
  run;
  data Sim_beds; 
       format nSim dMoni daily_cases daily_cases_scaled pHosp dInf2Hosp Day; 
       set temp(drop=_TYPE_ _FREQ_ rename=(y=Beds));
       nSim=&nSim; dMoni=&dMoni; daily_cases=&inc; daily_cases_scaled=&inc * &incSF; pHosp=&pHosp; dInf2Hosp=&dInf2Hosp;
  run;
  proc sql; drop table temp; quit;
options notes;
%put NOTE: Datasets have been successfully created.;
%mend;

%hosp_sim(nSim=3, dMoni=30, inc=20, incSF=1.22, pHosp=0.1, dInf2Hosp=7);
proc print data=Sim_beds(obs=10); run;
proc means data=Sim_beds n mean max; var Beds; run;
