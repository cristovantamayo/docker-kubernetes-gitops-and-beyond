package com.cristovantamayo.simpleapi.controllers;

import com.cristovantamayo.simpleapi.environment.SimpleService;
import com.cristovantamayo.simpleapi.model.Response;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class Controller {
    Logger logger = LoggerFactory.getLogger(Controller.class);

    @Autowired
    private SimpleService simpleService;

    @GetMapping(path = "/")
    public String isRunning(){
        return "{heath:true}";
    }

    @RequestMapping("/hello")
    public Response greeting() {
        logger.info("Endpoint /hello is called!");
        return new  Response("Hello World!", simpleService.retrieveInstanceInfo());
    }
}
